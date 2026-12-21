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
  });

  final int id;
  final NotificationType type;
  final String title;
  final String message;
  final bool isRead;
  final int? grievanceId;
  final String? ticketNumber;
  final String? createdAt;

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
    );
  }

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: (json['id'] as num?)?.toInt() ?? 0,
      type: NotificationType.fromString(json['type']?.toString()),
      title: json['title']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
      isRead: json['isRead'] as bool? ?? json['read'] as bool? ?? false,
      grievanceId: (json['grievanceId'] as num?)?.toInt(),
      ticketNumber: json['ticketNumber']?.toString(),
      createdAt: json['createdAt']?.toString(),
    );
  }
}
