import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gms_mobile/core/config/app_config.dart';
import 'package:gms_mobile/core/network/api_client.dart';
import 'package:gms_mobile/core/storage/secure_session_storage.dart';
import 'package:gms_mobile/core/theme/app_theme.dart';
import 'package:gms_mobile/core/theme/otp_dark_theme.dart';
import 'package:gms_mobile/l10n/app_localizations.dart';
import 'package:gms_mobile/models/auth_models.dart';
import 'package:gms_mobile/models/grievance_models.dart';
import 'package:gms_mobile/models/notification_models.dart';
import 'package:gms_mobile/providers/app_providers.dart';
import 'package:gms_mobile/screens/intro_screen.dart';
import 'package:gms_mobile/screens/login_screen.dart';
import 'package:gms_mobile/services/otp_auth_delegate.dart';
import 'package:gms_mobile/widgets/grievance_card.dart';
import 'package:gms_mobile/widgets/grievance_chat_sheet.dart';
import 'package:gms_mobile/widgets/grievance_progress_tracker.dart';

class _FakeSessionStorage implements SessionStorage {
  String? _token;
  int? _expiresAt;
  String? _refreshToken;
  int? _refreshExpiresAt;
  AuthUser? _user;
  String? _locale;

  @override
  Future<String?> readLocale() async => _locale;

  @override
  Future<void> saveLocale(String languageCode) async {
    _locale = languageCode;
  }

  @override
  Future<void> clearSession() async {
    _token = null;
    _expiresAt = null;
    _refreshToken = null;
    _refreshExpiresAt = null;
    _user = null;
  }

  @override
  Future<bool> isTokenExpired() async => _token == null;

  @override
  Future<bool> isRefreshTokenExpired() async => _refreshToken == null;

  @override
  Future<int?> readExpiresAt() async => _expiresAt;

  @override
  Future<String?> readRefreshToken() async => _refreshToken;

  @override
  Future<int?> readRefreshExpiresAt() async => _refreshExpiresAt;

  @override
  Future<String?> readToken() async => _token;

  @override
  Future<AuthUser?> readUser() async => _user;

  @override
  Future<void> saveSession({
    required String token,
    required int expiresInMinutes,
    required AuthUser user,
    String? refreshToken,
    int? refreshExpiresInDays,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    _token = token;
    _expiresAt = now + (expiresInMinutes * 60000);
    if (refreshToken != null && refreshToken.isNotEmpty) {
      _refreshToken = refreshToken;
      if (refreshExpiresInDays != null) {
        _refreshExpiresAt =
            now + (refreshExpiresInDays * Duration.millisecondsPerDay);
      }
    }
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

  testWidgets(
    'Phone screen enables Continue only with valid number and fills QA chips',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sessionStorageProvider.overrideWithValue(_FakeSessionStorage()),
            otpAuthDelegateProvider.overrideWithValue(DemoOtpAuthDelegate()),
          ],
          child: MaterialApp(
            theme: OtpDarkTheme.themeData,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const LoginScreen(),
          ),
        ),
      );

      expect(find.text('Phone number'), findsOneWidget);
      expect(
        find.text(
          'Enter your phone number to receive a 6-digit verification code.',
        ),
        findsOneWidget,
      );
      expect(find.text('+91'), findsOneWidget);

      final continueBtn = find.widgetWithText(ElevatedButton, 'Continue');
      expect(tester.widget<ElevatedButton>(continueBtn).onPressed, isNull);

      // Too short -> still disabled
      await tester.enterText(find.byType(TextField).first, '1234567');
      await tester.pump();
      expect(tester.widget<ElevatedButton>(continueBtn).onPressed, isNull);

      // Valid via QA chip -> enabled
      await tester.tap(find.text('Pre-seeded Test Accounts (Dev / QA)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Employee · 9876543210'));
      await tester.pump();
      expect(tester.widget<ElevatedButton>(continueBtn).onPressed, isNotNull);
    },
  );

  testWidgets(
    'Full OTP flow: send -> wrong code error & clear -> 123456 -> verified -> start over',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sessionStorageProvider.overrideWithValue(_FakeSessionStorage()),
            otpAuthDelegateProvider.overrideWithValue(DemoOtpAuthDelegate()),
          ],
          child: MaterialApp(
            theme: OtpDarkTheme.themeData,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const LoginScreen(),
          ),
        ),
      );

      // Enter valid phone number and tap Continue
      await tester.enterText(find.byType(TextField).first, '9876543210');
      await tester.pump();
      await tester.tap(find.widgetWithText(ElevatedButton, 'Continue'));
      await tester.pump();

      // Sending overlay appears
      expect(find.text('Sending code...'), findsOneWidget);

      // Wait for 800ms demo send + route transition
      await tester.pump(OtpDarkDurations.demoDelay);
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Confirmation'), findsOneWidget);
      expect(find.text('Help?'), findsNothing);
      expect(find.textContaining('Resend code in'), findsOneWidget);

      // Paste wrong code 000000
      await tester.enterText(find.byType(TextField).first, '000000');
      await tester.pump();
      // Auto-submit delay (200ms)
      await tester.pump(OtpDarkDurations.autoSubmitDelay);
      await tester.pump();

      expect(find.text('Verifying...'), findsOneWidget);

      // Wait for 800ms demo verify -> error state
      await tester.pump(OtpDarkDurations.demoDelay);
      await tester.pump();

      expect(find.text('Wrong code. Try again.'), findsOneWidget);

      // After 900ms boxes auto-clear while keeping error text
      await tester.pump(OtpDarkDurations.errorAutoClear);
      await tester.pump();
      expect(find.text('Wrong code. Try again.'), findsOneWidget);
      final firstBox = tester.widget<TextField>(find.byType(TextField).first);
      expect(firstBox.controller?.text, isEmpty);

      // Paste valid demo code 123456
      await tester.enterText(
        find.byType(TextField).first,
        OtpAuthDelegate.demoCode,
      );
      await tester.pump();
      await tester.pump(OtpDarkDurations.autoSubmitDelay);
      await tester.pump();

      expect(find.text('Verifying...'), findsOneWidget);

      // Wait for 800ms verify -> 1500ms success animation -> route fade
      await tester.pump(OtpDarkDurations.demoDelay);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      expect(find.text('Verified'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 900));
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text("You're verified"), findsOneWidget);
      expect(find.text('+91 9876543210 is now confirmed.'), findsOneWidget);
      expect(find.text('Continue to Portal'), findsNothing);
      expect(find.text('Start over'), findsNothing);

      // Automatically redirects back after brief confirmation delay
      await tester.pump(const Duration(milliseconds: 1300));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Phone number'), findsOneWidget);
      final phoneField = tester.widget<TextField>(find.byType(TextField).first);
      expect(phoneField.controller?.text, isEmpty);
    },
  );

  testWidgets('IntroScreen settles and displays branding, features, and CTA', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sessionStorageProvider.overrideWithValue(_FakeSessionStorage()),
        ],
        child: Consumer(
          builder: (context, ref, _) => MaterialApp(
            theme: OtpDarkTheme.themeData,
            locale: ref.watch(localeProvider),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const MediaQuery(
              data: MediaQueryData(
                size: Size(390, 844),
                disableAnimations: true,
              ),
              child: IntroScreen(),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('HEG · GMS'), findsOneWidget);
    expect(find.text('HEG Grievance Portal'), findsOneWidget);
    expect(find.text('Your voice,\nheard safely.'), findsOneWidget);
    expect(find.text('Anonymous or named'), findsOneWidget);
    expect(find.text('Voice & file evidence'), findsOneWidget);
    expect(find.text('Live SLA tracking'), findsOneWidget);
    expect(find.text('Get Started'), findsOneWidget);

    // Switch to Hindi via top-right toggle
    await tester.tap(find.text('हिं'));
    await tester.pumpAndSettle();
    expect(find.text('शुरू करें'), findsOneWidget);
    expect(find.text('HEG शिकायत पोर्टल'), findsOneWidget);
  });

  testWidgets('GrievanceCard does not overflow when all badges are present', (
    tester,
  ) async {
    final grievance = Grievance.fromJson({
      'id': 42,
      'ticketNumber': 'GRV-2026-0042',
      'title': 'Safety equipment unavailable on night shift',
      'description': 'Need replacement PPE kits at the main assembly floor.',
      'status': 'IN_PROGRESS',
      'priority': 'URGENT',
      'isAnonymous': true,
      'isOverdue': true,
      'categoryName': 'Workplace Safety',
      'departmentName': 'Operations',
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SizedBox(
            width: 360,
            child: GrievanceCard(grievance: grievance, onTap: () {}),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('GRV-2026-0042'), findsOneWidget);
    expect(find.text('OVERDUE'), findsOneWidget);
    expect(find.text('Anonymous'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('AppNotification parses STOMP eventType and AppConfig.wsUrl', () {
    final notif = AppNotification.fromJson({
      'id': 42,
      'grievanceId': 7,
      'eventType': 'NEW_REPLY',
      'title': 'New reply',
      'message': 'HR replied to your grievance.',
      'isRead': false,
      'createdAt': '2026-12-21T13:45:00',
      'readAt': null,
    });
    expect(notif.id, 42);
    expect(notif.grievanceId, 7);
    expect(notif.type, NotificationType.newReply);
    expect(notif.isRead, isFalse);
    expect(AppConfig.wsUrl, endsWith('/ws'));
    expect(AppConfig.wsUrl.startsWith('ws'), isTrue);
  });

  test('AppNotification enforces role and recipient scoping', () {
    const employee = AuthUser(
      id: 10,
      companyId: 1,
      companyName: 'Demo',
      fullName: 'Rahul',
      email: 'r@example.com',
      mobile: '9876543210',
      role: UserRole.employee,
    );
    const admin = AuthUser(
      id: 20,
      companyId: 1,
      companyName: 'Demo',
      fullName: 'Anita',
      email: 'a@example.com',
      mobile: '9876543211',
      role: UserRole.admin,
    );

    final forEmployeeOnly = AppNotification.fromJson({
      'id': 1,
      'eventType': 'STATUS_UPDATED',
      'title': 'Updated',
      'message': 'Status changed',
      'isRead': false,
      'recipientUserId': 10,
      'targetRole': 'EMPLOYEE',
    });
    expect(forEmployeeOnly.isVisibleFor(employee), isTrue);
    expect(forEmployeeOnly.isVisibleFor(admin), isFalse);

    final slaAlert = AppNotification.fromJson({
      'id': 2,
      'eventType': 'SLA_OVERDUE',
      'title': 'Overdue',
      'message': 'Ticket overdue',
      'isRead': false,
    });
    expect(slaAlert.isVisibleFor(employee), isFalse);
    expect(slaAlert.isVisibleFor(admin), isTrue);
  });

  test('ApiException preserves backend message for OTP 404 and 409', () {
    const msg404 =
        "We couldn't find an eligible HEG account for this mobile number.";
    const msg409 =
        'We found more than one employee record linked to this mobile number.';

    for (final entry in [(404, msg404), (409, msg409)]) {
      final opts = RequestOptions(path: '/auth/otp/request');
      final dioErr = DioException(
        requestOptions: opts,
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: opts,
          statusCode: entry.$1,
          data: {'message': entry.$2},
        ),
      );
      final parsed = ApiException.fromDioException(dioErr, isAuthOtpFlow: true);
      expect(parsed.statusCode, entry.$1);
      expect(parsed.message, entry.$2);
    }
  });

  testWidgets('GrievanceVerticalTimeline displays dates, actors, and remark', (
    tester,
  ) async {
    final g = Grievance.fromJson({
      'id': 99,
      'ticketNumber': 'GRV-2026-0099',
      'title': 'Washroom repair',
      'description': 'Flush not working.',
      'status': 'RESOLVED',
      'priority': 'URGENT',
      'isAnonymous': false,
      'departmentName': 'HR',
      'assignedToName': 'Anita Rao',
      'createdAt': '2026-12-20T10:15:00',
      'replies': [
        {
          'id': 1,
          'message': 'Internal HR note',
          'isInternalNote': true,
          'createdByName': 'Anita Rao',
          'createdAt': '2026-12-20T12:00:00',
        },
        {
          'id': 2,
          'message': 'Resolution Remark: Plumber replaced the flush valve.',
          'isInternalNote': false,
          'createdByName': 'Anita Rao',
          'createdAt': '2026-12-21T16:30:00',
        },
      ],
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: SingleChildScrollView(
            child: GrievanceVerticalTimeline(grievance: g),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Plumber replaced the flush valve.'), findsOneWidget);
    expect(find.text('Internal HR note'), findsNothing);
    expect(find.textContaining('20 Dec 2026'), findsWidgets);
    expect(find.textContaining('21 Dec 2026'), findsOneWidget);
    expect(find.textContaining('Anita Rao'), findsWidgets);
  });

  test('OtpVerifyResponse parses refreshToken and refreshExpiresInDays', () {
    final res = OtpVerifyResponse.fromJson({
      'token': 'access-jwt',
      'tokenType': 'Bearer',
      'expiresInMinutes': 120,
      'refreshToken': 'opaque-refresh-123',
      'refreshExpiresInDays': 90,
      'user': {
        'id': 7,
        'companyId': 1,
        'companyName': 'HEG',
        'fullName': 'Anita Rao',
        'email': 'anita@heg.com',
        'mobile': '9876543211',
        'role': 'ADMIN',
      },
    });
    expect(res.token, 'access-jwt');
    expect(res.expiresInMinutes, 120);
    expect(res.refreshToken, 'opaque-refresh-123');
    expect(res.refreshExpiresInDays, 90);
    expect(res.user.role, UserRole.admin);
  });

  testWidgets('GrievanceChatSheet hides reply box when grievance is RESOLVED', (
    tester,
  ) async {
    final resolved = Grievance.fromJson({
      'id': 101,
      'ticketNumber': 'GRV-2026-0101',
      'title': 'Resolved Ticket',
      'description': 'Already resolved.',
      'status': 'RESOLVED',
      'priority': 'LOW',
      'isAnonymous': false,
      'replies': [],
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sessionStorageProvider.overrideWithValue(_FakeSessionStorage()),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: GrievanceChatSheet(
              initialGrievance: resolved,
              isAdminMode: true,
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(TextField), findsNothing);
    expect(
      find.text(
        'This grievance is resolved and closed. Please raise a new grievance if you need further assistance.',
      ),
      findsOneWidget,
    );
  });
}
