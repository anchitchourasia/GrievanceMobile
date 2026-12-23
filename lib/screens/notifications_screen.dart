import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/network/api_client.dart';
import '../core/theme/app_theme.dart';
import '../l10n/app_localizations.dart';
import '../models/auth_models.dart';
import '../models/notification_models.dart';
import '../providers/app_providers.dart';
import '../widgets/animated_entrance.dart';
import '../widgets/app_shell.dart';
import '../widgets/grievance_card.dart';
import '../widgets/status_badges.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  List<AppNotification> _notifications = const [];
  bool _loading = true;
  bool _markingAll = false;
  String? _error;
  StreamSubscription<AppNotification>? _notifSub;
  StreamSubscription<void>? _syncSub;
  int? _activeUserId;

  @override
  void initState() {
    super.initState();
    _activeUserId = ref.read(authStateProvider).user?.id;
    _loadNotifications();
    final ws = ref.read(webSocketServiceProvider);
    _notifSub = ws.notificationsStream.listen(_onIncomingNotification);
    _syncSub = ws.reconnectSyncStream.listen((_) {
      if (mounted) _loadNotifications();
    });
  }

  @override
  void dispose() {
    _notifSub?.cancel();
    _syncSub?.cancel();
    super.dispose();
  }

  void _onIncomingNotification(AppNotification incoming) {
    final user = ref.read(authStateProvider).user;
    if (!mounted || user == null || incoming.isRead) return;
    if (!incoming.isVisibleFor(user)) return;
    // Deduplicate by notification id so live push + REST fetch never duplicate.
    if (_notifications.any((n) => n.id == incoming.id)) return;
    setState(() {
      _notifications = [incoming, ..._notifications];
    });
  }

  Future<void> _loadNotifications() async {
    final requestUser = ref.read(authStateProvider).user;
    if (requestUser == null) {
      if (mounted) {
        setState(() {
          _notifications = const [];
          _loading = false;
        });
      }
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await ref
          .read(notificationServiceProvider)
          .getNotifications(unreadOnly: true);
      final currentUser = ref.read(authStateProvider).user;
      if (!mounted || currentUser == null || currentUser.id != requestUser.id) {
        return;
      }
      final scoped = list.where((n) => n.isVisibleFor(currentUser)).toList();
      setState(() => _notifications = scoped);
      ref.read(unreadNotificationCountProvider.notifier).refresh();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _markAllRead() async {
    setState(() {
      _markingAll = true;
      _error = null;
    });
    try {
      final updated = await ref
          .read(notificationServiceProvider)
          .markAllAsRead();
      if (!mounted) return;
      ref.read(unreadNotificationCountProvider.notifier).setCount(0);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Marked $updated notification(s) as read'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      await _loadNotifications();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _markingAll = false);
    }
  }

  Future<void> _onTapNotification(AppNotification item) async {
    if (!item.isRead) {
      try {
        await ref.read(notificationServiceProvider).markAsRead(item.id);
        ref.read(unreadNotificationCountProvider.notifier).decrement();
      } on ApiException catch (e) {
        if (mounted) setState(() => _error = e.message);
      }
    }

    if (!mounted) return;
    setState(() {
      _notifications = _notifications.where((n) => n.id != item.id).toList();
    });

    if (item.grievanceId == null) return;
    final user = ref.read(authStateProvider).user;
    final isAdmin =
        user?.role == UserRole.admin || user?.role == UserRole.superAdmin;
    final path = isAdmin
        ? '/admin/grievances/${item.grievanceId}'
        : '/employee/grievances/${item.grievanceId}';
    await context.push(path);
    if (mounted) _loadNotifications();
  }

  (Color fg, Color bg, IconData icon) _styleForType(NotificationType type) {
    switch (type) {
      case NotificationType.slaOverdue:
        return (AppColors.danger, AppColors.dangerSoft, Icons.error_outline);
      case NotificationType.slaWarning:
        return (
          AppColors.warning,
          AppColors.warningSoft,
          Icons.warning_amber_rounded,
        );
      case NotificationType.newReply:
        return (AppColors.primary, AppColors.primarySoft, Icons.chat_outlined);
      case NotificationType.grievanceAssigned:
        return (
          AppColors.primary,
          AppColors.primarySoft,
          Icons.assignment_ind_outlined,
        );
      case NotificationType.statusUpdated:
        return (
          AppColors.success,
          AppColors.successSoft,
          Icons.sync_alt_outlined,
        );
      case NotificationType.grievanceSubmitted:
        return (
          AppColors.textSecondary,
          AppColors.bgSubtle,
          Icons.assignment_outlined,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = ref.watch(authStateProvider).user?.id;
    if (currentUserId != _activeUserId) {
      _activeUserId = currentUserId;
      _notifications = const [];
      Future.microtask(_loadNotifications);
    }
    final unreadLocal = _notifications.where((n) => !n.isRead).length;

    final l10n = AppLocalizations.of(context);
    return AppShell(
      title: l10n.notificationsTitle,
      actions: [
        IconButton(
          tooltip: l10n.refresh,
          onPressed: _loading ? null : _loadNotifications,
          icon: const Icon(Icons.refresh),
        ),
      ],
      body: RefreshIndicator(
        onRefresh: _loadNotifications,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                TextButton.icon(
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  onPressed: () {
                    final user = ref.read(authStateProvider).user;
                    context.go(user?.role.homeRoute ?? '/employee');
                  },
                  icon: const Icon(Icons.arrow_back, size: 18),
                  label: const Text('Back to Dashboard'),
                ),
                const Spacer(),
                if (unreadLocal > 0)
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                    ),
                    onPressed: _markingAll ? null : _markAllRead,
                    icon: const Icon(Icons.done_all, size: 16),
                    label: Text(_markingAll ? 'Marking...' : 'Mark All Read'),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (_error != null) ...[
              AlertBanner(message: _error!),
              const SizedBox(height: 12),
            ],
            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_notifications.isEmpty)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 32,
                ),
                decoration: BoxDecoration(
                  color: AppColors.bgSurface,
                  borderRadius: BorderRadius.circular(AppRadii.md),
                  border: Border.all(color: AppColors.borderColor),
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: const BoxDecoration(
                        color: AppColors.bgSubtle,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.notifications_none,
                        size: 32,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'All caught up',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'New notifications and requests will appear here.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              )
            else
              ..._notifications.asMap().entries.map((entry) {
                final item = entry.value;
                final (fg, bg, icon) = _styleForType(item.type);
                final isUnread = !item.isRead;
                return StaggeredFadeSlide(
                  index: entry.key,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Material(
                      color: isUnread
                          ? AppColors.primarySoft.withValues(alpha: 0.38)
                          : AppColors.bgSurface,
                      borderRadius: BorderRadius.circular(AppRadii.md),
                      child: InkWell(
                        onTap: () => _onTapNotification(item),
                        borderRadius: BorderRadius.circular(AppRadii.md),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(AppRadii.md),
                            border: Border.all(
                              color: isUnread
                                  ? AppColors.primary.withValues(alpha: 0.35)
                                  : AppColors.borderColor,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 28,
                                    height: 28,
                                    decoration: BoxDecoration(
                                      color: bg,
                                      borderRadius: BorderRadius.circular(
                                        AppRadii.sm,
                                      ),
                                    ),
                                    child: Icon(icon, size: 16, color: fg),
                                  ),
                                  const SizedBox(width: 8),
                                  StatusPill(
                                    label: item.type.label,
                                    foreground: fg,
                                    background: bg,
                                  ),
                                  const Spacer(),
                                  Text(
                                    formatDisplayDate(item.createdAt),
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                  if (isUnread) ...[
                                    const SizedBox(width: 8),
                                    Container(
                                      width: 9,
                                      height: 9,
                                      decoration: const BoxDecoration(
                                        color: AppColors.glacierCyan,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.title,
                                          style: TextStyle(
                                            fontSize: 15.5,
                                            fontWeight: isUnread
                                                ? FontWeight.w700
                                                : FontWeight.w600,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                        if (item.message.isNotEmpty) ...[
                                          const SizedBox(height: 5),
                                          Text(
                                            item.message,
                                            style: const TextStyle(
                                              fontSize: 14.5,
                                              color: AppColors.textSecondary,
                                              height: 1.45,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  if (item.grievanceId != null) ...[
                                    const SizedBox(width: 8),
                                    const Icon(
                                      Icons.chevron_right,
                                      size: 20,
                                      color: AppColors.textMuted,
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
