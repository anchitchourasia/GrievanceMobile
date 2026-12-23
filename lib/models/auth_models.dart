import 'dart:convert';

enum UserRole {
  employee('EMPLOYEE', 'Employee', '/employee'),
  admin('ADMIN', 'HR Admin', '/admin'),
  superAdmin('SUPER_ADMIN', 'Super Admin', '/super-admin');

  const UserRole(this.apiValue, this.label, this.homeRoute);

  final String apiValue;
  final String label;
  final String homeRoute;

  static UserRole fromString(String? value) {
    return UserRole.values.firstWhere(
      (r) => r.apiValue == value?.toUpperCase(),
      orElse: () => UserRole.employee,
    );
  }
}

class AuthUser {
  const AuthUser({
    required this.id,
    required this.companyId,
    required this.companyName,
    required this.fullName,
    required this.email,
    required this.mobile,
    required this.role,
    this.department,
  });

  final int id;
  final int companyId;
  final String companyName;
  final String fullName;
  final String email;
  final String mobile;
  final UserRole role;
  final String? department;

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      id: (json['id'] as num?)?.toInt() ?? 0,
      companyId: (json['companyId'] as num?)?.toInt() ?? 0,
      companyName: json['companyName']?.toString() ?? '',
      fullName: json['fullName']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      mobile: json['mobile']?.toString() ?? '',
      role: UserRole.fromString(json['role']?.toString()),
      department: json['department']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'companyId': companyId,
    'companyName': companyName,
    'fullName': fullName,
    'email': email,
    'mobile': mobile,
    'role': role.apiValue,
    'department': department,
  };

  String toJsonString() => jsonEncode(toJson());

  factory AuthUser.fromJsonString(String source) =>
      AuthUser.fromJson(jsonDecode(source) as Map<String, dynamic>);
}

class OtpRequestResponse {
  const OtpRequestResponse({
    required this.message,
    required this.channel,
    required this.expiresInMinutes,
  });

  final String message;
  final String channel;
  final int expiresInMinutes;

  factory OtpRequestResponse.fromJson(Map<String, dynamic> json) {
    return OtpRequestResponse(
      message: json['message']?.toString() ?? 'OTP sent.',
      channel: json['channel']?.toString() ?? 'SMS',
      expiresInMinutes: (json['expiresInMinutes'] as num?)?.toInt() ?? 5,
    );
  }
}

class OtpVerifyResponse {
  const OtpVerifyResponse({
    required this.token,
    required this.tokenType,
    required this.expiresInMinutes,
    required this.user,
    this.refreshToken,
    this.refreshExpiresInDays,
  });

  final String token;
  final String tokenType;
  final int expiresInMinutes;
  final String? refreshToken;
  final int? refreshExpiresInDays;
  final AuthUser user;

  factory OtpVerifyResponse.fromJson(Map<String, dynamic> json) {
    return OtpVerifyResponse(
      token: json['token']?.toString() ?? '',
      tokenType: json['tokenType']?.toString() ?? 'Bearer',
      expiresInMinutes: (json['expiresInMinutes'] as num?)?.toInt() ?? 60,
      refreshToken: json['refreshToken']?.toString(),
      refreshExpiresInDays: (json['refreshExpiresInDays'] as num?)?.toInt(),
      user: AuthUser.fromJson(json['user'] as Map<String, dynamic>),
    );
  }
}
