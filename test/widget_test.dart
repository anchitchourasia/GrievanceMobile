import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gms_mobile/core/storage/secure_session_storage.dart';
import 'package:gms_mobile/core/theme/app_theme.dart';
import 'package:gms_mobile/models/auth_models.dart';
import 'package:gms_mobile/models/grievance_models.dart';
import 'package:gms_mobile/models/notification_models.dart';
import 'package:gms_mobile/providers/app_providers.dart';
import 'package:gms_mobile/screens/login_screen.dart';

class _FakeSessionStorage implements SessionStorage {
  String? _token;
  int? _expiresAt;
  AuthUser? _user;

  @override
  Future<void> clearSession() async {
    _token = null;
    _expiresAt = null;
    _user = null;
  }

  @override
  Future<bool> isTokenExpired() async => _token == null;

  @override
  Future<int?> readExpiresAt() async => _expiresAt;

  @override
  Future<String?> readToken() async => _token;

  @override
  Future<AuthUser?> readUser() async => _user;

  @override
  Future<void> saveSession({
    required String token,
    required int expiresInMinutes,
    required AuthUser user,
  }) async {
    _token = token;
    _expiresAt =
        DateTime.now().millisecondsSinceEpoch + (expiresInMinutes * 60000);
    _user = user;
  }

  @override
  Future<void> updateUser(AuthUser user) async {
    _user = user;
  }
}

void main() {
  test('AuthUser serializes and deserializes with UserRole', () {
    const user = AuthUser(
      id: 1,
      companyId: 1,
      companyName: 'Demo Corp',
      fullName: 'Rahul',
      email: 'rahul.employee@democorp.in',
      mobile: '9876543210',
      role: UserRole.employee,
      department: 'Operations',
    );

    final decoded = AuthUser.fromJsonString(user.toJsonString());
    expect(decoded.id, 1);
    expect(decoded.companyName, 'Demo Corp');
    expect(decoded.role, UserRole.employee);
    expect(decoded.role.homeRoute, '/employee');
  });

  test('Grievance model handles anonymous submitter and attachments', () {
    final g = Grievance.fromJson({
      'id': 42,
      'ticketNumber': 'GMS-2026-0042',
      'title': 'Payroll delay',
      'description': 'Salary not credited',
      'status': 'IN_REVIEW',
      'priority': 'HIGH',
      'isAnonymous': true,
      'language': 'en-IN',
      'createdByName': 'Rahul',
      'attachments': [
        {'id': 7, 'fileName': 'slip.pdf', 'fileSize': 2097152},
      ],
    });

    expect(g.displayTicket, 'GMS-2026-0042');
    expect(g.displaySubmitter, 'Anonymous');
    expect(g.attachments.length, 1);
    expect(g.attachments.first.formattedSizeMb, '2.00 MB');
  });

  test('AppNotification parses NotificationType and read state', () {
    final n = AppNotification.fromJson({
      'id': 12,
      'type': 'SLA_OVERDUE',
      'title': 'Ticket overdue',
      'message': 'GMS-2026-0042 exceeded SLA',
      'isRead': false,
      'grievanceId': 42,
      'createdAt': '2026-12-18T14:22:55',
    });

    expect(n.id, 12);
    expect(n.type, NotificationType.slaOverdue);
    expect(n.isRead, false);
    expect(n.grievanceId, 42);
    expect(n.copyWith(isRead: true).isRead, true);
  });

  testWidgets('LoginScreen renders branding and pre-seeded test accounts',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sessionStorageProvider.overrideWithValue(_FakeSessionStorage()),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const LoginScreen(),
        ),
      ),
    );

    expect(find.text('Grievance Portal'), findsOneWidget);
    expect(find.text('Send One-Time Password'), findsOneWidget);

    await tester.tap(find.text('Pre-seeded Test Accounts (Dev / QA)'));
    await tester.pumpAndSettle();

    expect(find.text('Employee · 9876543210'), findsOneWidget);
    expect(find.text('HR Admin · 9876543211'), findsOneWidget);
    expect(find.text('Super Admin · 9999999999'), findsOneWidget);

    await tester.tap(find.text('Employee · 9876543210'));
    await tester.pump();
    final field = tester.widget<TextField>(find.byType(TextField).first);
    expect(field.controller?.text, '9876543210');
  });
}
