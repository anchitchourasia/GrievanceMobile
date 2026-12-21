import 'package:dio/dio.dart';

import '../core/network/api_client.dart';
import '../models/notification_models.dart';

class NotificationService {
  NotificationService(this._client);

  final ApiClient _client;

  Future<List<AppNotification>> getNotifications({
    bool unreadOnly = false,
  }) async {
    try {
      final response = await _client.dio.get<List<dynamic>>(
        '/notifications',
        queryParameters: {'unreadOnly': unreadOnly},
      );
      return (response.data ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(AppNotification.fromJson)
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<int> getUnreadCount() async {
    try {
      final response = await _client.dio.get<Map<String, dynamic>>(
        '/notifications/unread-count',
      );
      return (response.data?['unreadCount'] as num?)?.toInt() ?? 0;
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> markAsRead(int id) async {
    try {
      await _client.dio.patch<dynamic>('/notifications/$id/read');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<int> markAllAsRead() async {
    try {
      final response = await _client.dio.patch<Map<String, dynamic>>(
        '/notifications/read-all',
      );
      return (response.data?['updated'] as num?)?.toInt() ?? 0;
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}
