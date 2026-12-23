import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:stomp_dart_client/stomp_dart_client.dart';

import '../core/config/app_config.dart';
import '../models/auth_models.dart';
import '../models/notification_models.dart';

class DashboardRefreshEvent {
  const DashboardRefreshEvent({
    required this.eventType,
    this.grievanceId,
    this.ticketNumber,
    this.occurredAt,
  });

  final String eventType;
  final int? grievanceId;
  final String? ticketNumber;
  final String? occurredAt;

  factory DashboardRefreshEvent.fromJson(Map<String, dynamic> json) {
    return DashboardRefreshEvent(
      eventType: json['eventType']?.toString() ?? '',
      grievanceId: (json['grievanceId'] as num?)?.toInt(),
      ticketNumber: json['ticketNumber']?.toString(),
      occurredAt: json['occurredAt']?.toString(),
    );
  }
}

/// Real-time STOMP WebSocket client for server-push notifications and
/// admin dashboard refresh pings. Never sends SEND frames.
class WebSocketService {
  WebSocketService({this.onConnected, this.onUnreadCount});

  final void Function()? onConnected;
  final void Function(int unreadCount)? onUnreadCount;

  static const List<Duration> _backoffSteps = [
    Duration(seconds: 2),
    Duration(seconds: 5),
    Duration(seconds: 10),
  ];

  final _notificationsController =
      StreamController<AppNotification>.broadcast();
  final _dashboardRefreshController =
      StreamController<DashboardRefreshEvent>.broadcast();
  final _reconnectSyncController = StreamController<void>.broadcast();

  Stream<AppNotification> get notificationsStream =>
      _notificationsController.stream;
  Stream<DashboardRefreshEvent> get dashboardRefreshStream =>
      _dashboardRefreshController.stream;
  Stream<void> get reconnectSyncStream => _reconnectSyncController.stream;

  StompClient? _client;
  Timer? _reconnectTimer;
  int _backoffIndex = 0;
  bool _shouldReconnect = false;
  bool _isConnected = false;
  String? _activeToken;
  AuthUser? _activeUser;

  bool get isConnected => _isConnected;

  void connect({required AuthUser user, required String token}) {
    if (token.isEmpty) return;

    // Avoid duplicate connection if already active with the same token & user.
    if (_shouldReconnect &&
        _activeToken == token &&
        _activeUser?.id == user.id &&
        _client != null) {
      return;
    }

    // Reconnect cleanly when token changes or switching users.
    disconnect();

    _activeUser = user;
    _activeToken = token;
    _shouldReconnect = true;
    _backoffIndex = 0;
    _activateClient();
  }

  void _activateClient() {
    final token = _activeToken;
    final user = _activeUser;
    if (!_shouldReconnect || token == null || user == null) return;

    _reconnectTimer?.cancel();
    _client?.deactivate();

    final client = StompClient(
      config: StompConfig(
        url: AppConfig.wsUrl,
        stompConnectHeaders: {'Authorization': 'Bearer $token'},
        heartbeatIncoming: const Duration(milliseconds: 10000),
        heartbeatOutgoing: const Duration(milliseconds: 10000),
        // Manual backoff timer (2s -> 5s -> 10s) handles reconnects.
        reconnectDelay: Duration.zero,
        onConnect: (frame) {
          _isConnected = true;
          _backoffIndex = 0;
          _subscribe(user);
          onConnected?.call();
          _reconnectSyncController.add(null);
        },
        onDisconnect: (_) {
          _isConnected = false;
          _scheduleReconnect();
        },
        onWebSocketDone: () {
          _isConnected = false;
          _scheduleReconnect();
        },
        onWebSocketError: (dynamic error) {
          _isConnected = false;
          if (kDebugMode) {
            debugPrint('STOMP WebSocket error: $error');
          }
          _scheduleReconnect();
        },
        onStompError: (frame) {
          _isConnected = false;
          if (kDebugMode) {
            debugPrint('STOMP error: ${frame.body}');
          }
          // Do not spin-retry if server explicitly rejects auth.
          final msg = (frame.body ?? '').toLowerCase();
          if (msg.contains('unauthorized') ||
              msg.contains('expired') ||
              msg.contains('inactive')) {
            _shouldReconnect = false;
            return;
          }
          _scheduleReconnect();
        },
      ),
    );

    _client = client;
    client.activate();
  }

  void _subscribe(AuthUser user) {
    final client = _client;
    if (client == null) return;

    client.subscribe(
      destination: '/user/queue/notifications',
      callback: (frame) {
        if (!_shouldReconnect || _activeUser?.id != user.id) return;
        final body = frame.body;
        if (body == null || body.isEmpty) return;
        try {
          final json = jsonDecode(body) as Map<String, dynamic>;
          final notification = AppNotification.fromJson(json);
          if (!notification.isVisibleFor(user)) return;
          _notificationsController.add(notification);
        } catch (e) {
          if (kDebugMode) {
            debugPrint('Failed to parse NotificationDto: $e');
          }
        }
      },
    );

    client.subscribe(
      destination: '/user/queue/unread-count',
      callback: (frame) {
        if (!_shouldReconnect || _activeUser?.id != user.id) return;
        final body = frame.body;
        if (body == null || body.isEmpty) return;
        try {
          final json = jsonDecode(body) as Map<String, dynamic>;
          final count = (json['unreadCount'] as num?)?.toInt();
          if (count != null) {
            onUnreadCount?.call(count);
          }
        } catch (e) {
          if (kDebugMode) {
            debugPrint('Failed to parse unread-count payload: $e');
          }
        }
      },
    );

    if (user.role == UserRole.admin || user.role == UserRole.superAdmin) {
      client.subscribe(
        destination: '/topic/companies.${user.companyId}.dashboard',
        callback: (frame) {
          final body = frame.body;
          if (body == null || body.isEmpty) return;
          try {
            final json = jsonDecode(body) as Map<String, dynamic>;
            _dashboardRefreshController.add(
              DashboardRefreshEvent.fromJson(json),
            );
          } catch (e) {
            if (kDebugMode) {
              debugPrint('Failed to parse dashboard refresh event: $e');
            }
          }
        },
      );
    }
  }

  void _scheduleReconnect() {
    if (!_shouldReconnect) return;
    if (_reconnectTimer?.isActive == true) return;

    final delay =
        _backoffSteps[_backoffIndex.clamp(0, _backoffSteps.length - 1)];
    if (_backoffIndex < _backoffSteps.length - 1) {
      _backoffIndex++;
    }
    _reconnectTimer = Timer(delay, _activateClient);
  }

  void disconnect() {
    _shouldReconnect = false;
    _isConnected = false;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _activeToken = null;
    _activeUser = null;
    _client?.deactivate();
    _client = null;
  }

  void dispose() {
    disconnect();
    _notificationsController.close();
    _dashboardRefreshController.close();
    _reconnectSyncController.close();
  }
}
