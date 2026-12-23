import 'auth_models.dart';

enum NotificationType {
  grievanceSubmitted('GRIEVANCE_SUBMITTED', 'Grievance Submitted'),
  grievanceAssigned('GRIEVANCE_ASSIGNED', 'Grievance Assigned'),
  statusUpdated('STATUS_UPDATED', 'Status Updated'),
  newReply('NEW_REPLY', 'New Reply'),
  slaWarning('SLA_WARNING', 'SLA Warning'),
  slaOverdue('SLA_OVERDUE', 'SLA Overdue');

  const NotificationType(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static NotificationType fromString(String? value) {
    return NotificationType.values.firstWhere(
      (t) => t.apiValue == value?.toUpperCase(),
      orElse: () => NotificationType.statusUpdated,
    );
  }
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    required this.isRead,
    this.grievanceId,
    this.ticketNumber,
    this.createdAt,
    this.recipientUserId,
    this.targetRole,
  });

  final int id;
  final NotificationType type;
  final String title;
  final String message;
  final bool isRead;
  final int? grievanceId;
  final String? ticketNumber;
  final String? createdAt;
  final int? recipientUserId;
  final String? targetRole;

  /// Ensures notifications are only shown to the intended user/role.
  bool isVisibleFor(AuthUser user) {
    if (recipientUserId != null && recipientUserId != user.id) {
      return false;
    }
    if (targetRole != null &&
        targetRole!.isNotEmpty &&
        targetRole!.toUpperCase() != user.role.apiValue) {
      return false;
    }
    // Defensive role guard when backend omits recipientUserId/targetRole:
    // Employees should not receive admin-only queue alerts.
    if (recipientUserId == null &&
        targetRole == null &&
        user.role == UserRole.employee) {
      if (type == NotificationType.slaWarning ||
          type == NotificationType.slaOverdue) {
        return false;
      }
    }
    return true;
  }

  AppNotification copyWith({bool? isRead}) {
    return AppNotification(
      id: id,
      type: type,
      title: title,
      message: message,
      isRead: isRead ?? this.isRead,
      grievanceId: grievanceId,
      ticketNumber: ticketNumber,
      createdAt: createdAt,
      recipientUserId: recipientUserId,
      targetRole: targetRole,
    );
  }

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: (json['id'] as num?)?.toInt() ?? 0,
      type: NotificationType.fromString(
        json['eventType']?.toString() ?? json['type']?.toString(),
      ),
      title: json['title']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
      isRead: json['isRead'] as bool? ?? json['read'] as bool? ?? false,
      grievanceId: (json['grievanceId'] as num?)?.toInt(),
      ticketNumber: json['ticketNumber']?.toString(),
      createdAt: json['createdAt']?.toString(),
      recipientUserId:
          (json['recipientUserId'] as num?)?.toInt() ??
          (json['userId'] as num?)?.toInt(),
      targetRole:
          json['targetRole']?.toString() ??
          json['recipientRole']?.toString() ??
          json['role']?.toString(),
    );
  }
}
