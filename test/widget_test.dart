import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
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

class _FakeSessionStorage implements SessionStorage {
  String? _token;
  int? _expiresAt;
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

      // Start over clears number and returns to phone screen
      await tester.tap(find.widgetWithText(ElevatedButton, 'Start over'));
      await tester.pump();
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
    expect(find.text('Your voice,\nheard safely.'), findsOneWidget);
    expect(find.text('Anonymous or named'), findsOneWidget);
    expect(find.text('Voice & file evidence'), findsOneWidget);
    expect(find.text('Live SLA tracking'), findsOneWidget);
    expect(find.text('Get Started'), findsOneWidget);

    // Switch to Hindi via top-right toggle
    await tester.tap(find.text('हिं'));
    await tester.pumpAndSettle();
    expect(find.text('शुरू करें'), findsOneWidget);
    expect(find.text('कार्यस्थल शिकायत पोर्टल'), findsOneWidget);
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
    await tester.pumpAndSettle();

    expect(find.text('GRV-2026-0042'), findsOneWidget);
    expect(find.text('OVERDUE'), findsOneWidget);
    expect(find.text('Anonymous'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
