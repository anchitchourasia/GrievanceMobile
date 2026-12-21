class Department {
  const Department({
    required this.id,
    required this.name,
    required this.isActive,
  });

  final int id;
  final String name;
  final bool isActive;

  factory Department.fromJson(Map<String, dynamic> json) {
    return Department(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name']?.toString() ?? '',
      isActive: json['isActive'] as bool? ?? true,
    );
  }
}

class Category {
  const Category({
    required this.id,
    required this.name,
    required this.defaultSlaHours,
    required this.isActive,
  });

  final int id;
  final String name;
  final int defaultSlaHours;
  final bool isActive;

  factory Category.fromJson(Map<String, dynamic> json) {
    return Category(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name']?.toString() ?? '',
      defaultSlaHours: (json['defaultSlaHours'] as num?)?.toInt() ?? 48,
      isActive: json['isActive'] as bool? ?? true,
    );
  }
}

class ManagedUser {
  const ManagedUser({
    required this.id,
    required this.fullName,
    required this.email,
    required this.mobile,
    required this.role,
    required this.isActive,
    this.departmentId,
    this.departmentName,
  });

  final int id;
  final String fullName;
  final String email;
  final String mobile;
  final String role;
  final bool isActive;
  final int? departmentId;
  final String? departmentName;

  factory ManagedUser.fromJson(Map<String, dynamic> json) {
    return ManagedUser(
      id: (json['id'] as num?)?.toInt() ?? 0,
      fullName: json['fullName']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      mobile: json['mobile']?.toString() ?? '',
      role: json['role']?.toString() ?? 'EMPLOYEE',
      isActive: json['isActive'] as bool? ?? true,
      departmentId: (json['departmentId'] as num?)?.toInt(),
      departmentName:
          json['departmentName']?.toString() ?? json['department']?.toString(),
    );
  }
}

class Company {
  const Company({
    required this.id,
    required this.name,
    required this.isActive,
    this.code,
    this.domain,
    this.planType,
    this.maxEmployees,
  });

  final int id;
  final String name;
  final String? code;
  final String? domain;
  final String? planType;
  final int? maxEmployees;
  final bool isActive;

  factory Company.fromJson(Map<String, dynamic> json) {
    return Company(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name']?.toString() ?? '',
      code: json['code']?.toString(),
      domain: json['domain']?.toString(),
      planType: json['planType']?.toString(),
      maxEmployees: (json['maxEmployees'] as num?)?.toInt(),
      isActive: json['isActive'] as bool? ?? true,
    );
  }
}

class GrievanceAttachment {
  const GrievanceAttachment({
    required this.id,
    required this.fileName,
    this.originalFileName,
    this.fileSize,
    this.contentType,
    this.uploadedAt,
  });

  final int id;
  final String fileName;
  final String? originalFileName;
  final int? fileSize;
  final String? contentType;
  final String? uploadedAt;

  String get displayName =>
      (originalFileName != null && originalFileName!.isNotEmpty)
      ? originalFileName!
      : fileName;

  String get formattedSizeMb {
    if (fileSize == null) return '';
    final mb = fileSize! / (1024 * 1024);
    return '${mb.toStringAsFixed(2)} MB';
  }

  factory GrievanceAttachment.fromJson(Map<String, dynamic> json) {
    return GrievanceAttachment(
      id: (json['id'] as num?)?.toInt() ?? 0,
      fileName: json['fileName']?.toString() ?? 'attachment',
      originalFileName: json['originalFileName']?.toString(),
      fileSize: (json['fileSize'] as num?)?.toInt(),
      contentType: json['contentType']?.toString(),
      uploadedAt: json['uploadedAt']?.toString(),
    );
  }
}

class GrievanceReply {
  const GrievanceReply({
    required this.id,
    required this.message,
    required this.isInternalNote,
    this.createdByUserId,
    this.createdByName,
    this.createdByRole,
    this.createdByDepartment,
    this.createdAt,
  });

  final int id;
  final String message;
  final bool isInternalNote;
  final int? createdByUserId;
  final String? createdByName;
  final String? createdByRole;
  final String? createdByDepartment;
  final String? createdAt;

  factory GrievanceReply.fromJson(Map<String, dynamic> json) {
    final userMap = json['createdBy'] is Map<String, dynamic>
        ? json['createdBy'] as Map<String, dynamic>
        : null;
    return GrievanceReply(
      id: (json['id'] as num?)?.toInt() ?? 0,
      message: json['message']?.toString() ?? '',
      isInternalNote: json['isInternalNote'] as bool? ?? false,
      createdByUserId:
          (json['createdByUserId'] as num?)?.toInt() ??
          (userMap?['id'] as num?)?.toInt(),
      createdByName:
          json['createdByName']?.toString() ?? userMap?['fullName']?.toString(),
      createdByRole:
          json['createdByRole']?.toString() ??
          json['senderRole']?.toString() ??
          userMap?['role']?.toString(),
      createdByDepartment:
          json['createdByDepartment']?.toString() ??
          json['departmentName']?.toString() ??
          userMap?['departmentName']?.toString(),
      createdAt: json['createdAt']?.toString(),
    );
  }
}

class Grievance {
  const Grievance({
    required this.id,
    required this.title,
    required this.description,
    required this.status,
    required this.priority,
    required this.isAnonymous,
    required this.language,
    this.ticketNumber,
    this.categoryId,
    this.categoryName,
    this.departmentId,
    this.departmentName,
    this.assignedToUserId,
    this.assignedToName,
    this.createdByUserId,
    this.createdByName,
    this.createdAt,
    this.slaDueAt,
    this.isOverdue = false,
    this.attachments = const [],
    this.replies = const [],
  });

  final int id;
  final String? ticketNumber;
  final String title;
  final String description;
  final String status;
  final String priority;
  final bool isAnonymous;
  final String language;
  final int? categoryId;
  final String? categoryName;
  final int? departmentId;
  final String? departmentName;
  final int? assignedToUserId;
  final String? assignedToName;
  final int? createdByUserId;
  final String? createdByName;
  final String? createdAt;
  final String? slaDueAt;
  final bool isOverdue;
  final List<GrievanceAttachment> attachments;
  final List<GrievanceReply> replies;

  String get displayTicket => (ticketNumber != null && ticketNumber!.isNotEmpty)
      ? ticketNumber!
      : '#$id';

  String get displaySubmitter =>
      isAnonymous ? 'Anonymous' : (createdByName ?? 'Employee');

  factory Grievance.fromJson(Map<String, dynamic> json) {
    final rawAttachments = json['attachments'] as List<dynamic>? ?? const [];
    final rawReplies = json['replies'] as List<dynamic>? ?? const [];

    final assignedToMap = json['assignedTo'] is Map<String, dynamic>
        ? json['assignedTo'] as Map<String, dynamic>
        : null;
    final departmentMap = json['department'] is Map<String, dynamic>
        ? json['department'] as Map<String, dynamic>
        : null;

    return Grievance(
      id: (json['id'] as num?)?.toInt() ?? 0,
      ticketNumber: json['ticketNumber']?.toString(),
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      status: json['status']?.toString() ?? 'SUBMITTED',
      priority: json['priority']?.toString() ?? 'MEDIUM',
      isAnonymous: json['isAnonymous'] as bool? ?? false,
      language: json['language']?.toString() ?? 'en-IN',
      categoryId: (json['categoryId'] as num?)?.toInt(),
      categoryName: json['categoryName']?.toString(),
      departmentId:
          (json['departmentId'] as num?)?.toInt() ??
          (departmentMap?['id'] as num?)?.toInt(),
      departmentName:
          json['departmentName']?.toString() ??
          departmentMap?['name']?.toString(),
      assignedToUserId:
          (json['assignedToUserId'] as num?)?.toInt() ??
          (json['assignedToId'] as num?)?.toInt() ??
          (assignedToMap?['id'] as num?)?.toInt(),
      assignedToName:
          json['assignedToName']?.toString() ??
          json['assignedToUserName']?.toString() ??
          assignedToMap?['fullName']?.toString() ??
          assignedToMap?['name']?.toString(),
      createdByUserId: (json['createdByUserId'] as num?)?.toInt(),
      createdByName: json['createdByName']?.toString(),
      createdAt: json['createdAt']?.toString(),
      slaDueAt: json['slaDueAt']?.toString(),
      isOverdue: json['isOverdue'] as bool? ?? false,
      attachments: rawAttachments
          .whereType<Map<String, dynamic>>()
          .map(GrievanceAttachment.fromJson)
          .toList(),
      replies: rawReplies
          .whereType<Map<String, dynamic>>()
          .map(GrievanceReply.fromJson)
          .toList(),
    );
  }
}

class AdminDashboardStats {
  const AdminDashboardStats({
    required this.total,
    required this.submitted,
    required this.inReview,
    required this.inProgress,
    required this.pending,
    required this.overdue,
    required this.resolved,
  });

  final int total;
  final int submitted;
  final int inReview;
  final int inProgress;
  final int pending;
  final int overdue;
  final int resolved;

  factory AdminDashboardStats.fromJson(Map<String, dynamic> json) {
    return AdminDashboardStats(
      total: (json['total'] as num?)?.toInt() ?? 0,
      submitted: (json['submitted'] as num?)?.toInt() ?? 0,
      inReview: (json['inReview'] as num?)?.toInt() ?? 0,
      inProgress: (json['inProgress'] as num?)?.toInt() ?? 0,
      pending: (json['pending'] as num?)?.toInt() ?? 0,
      overdue: (json['overdue'] as num?)?.toInt() ?? 0,
      resolved: (json['resolved'] as num?)?.toInt() ?? 0,
    );
  }
}
