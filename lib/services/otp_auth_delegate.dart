import '../core/network/api_client.dart';
import '../core/theme/otp_dark_theme.dart';
import '../models/auth_models.dart';
import 'auth_service.dart';

/// Injectable abstraction for sending and verifying OTP codes.
///
/// Returns `null` on success and a human-readable error message on failure.
abstract class OtpAuthDelegate {
  /// Demo OTP code accepted by [DemoOtpAuthDelegate].
  static const String demoCode = '123456';

  Future<String?> sendCode({required String phoneNumber});

  Future<String?> verifyCode({
    required String phoneNumber,
    required String code,
  });

  /// Last successful GMS verify response (only populated by real API delegate).
  OtpVerifyResponse? get lastVerifyResponse => null;

  /// Last OTP request metadata (only populated by real API delegate).
  OtpRequestResponse? get lastRequestResponse => null;

  /// Whether this delegate is backed by a simulated demo implementation.
  bool get isDemo => false;
}

/// Local demo implementation so the OTP flow works without a running backend.
class DemoOtpAuthDelegate extends OtpAuthDelegate {
  @override
  bool get isDemo => true;

  @override
  Future<String?> sendCode({required String phoneNumber}) async {
    await Future<void>.delayed(OtpDarkDurations.demoDelay);
    final digits = phoneNumber.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 8) {
      return 'Please enter a valid phone number.';
    }
    return null;
  }

  @override
  Future<String?> verifyCode({
    required String phoneNumber,
    required String code,
  }) async {
    await Future<void>.delayed(OtpDarkDurations.demoDelay);
    if (code.trim() == OtpAuthDelegate.demoCode) {
      return null;
    }
    return 'Wrong code. Try again.';
  }
}

/// Production delegate wired to the real GMS `/api/v1/auth/otp/*` endpoints.
class GmsOtpAuthDelegate extends OtpAuthDelegate {
  GmsOtpAuthDelegate(this._authService);

  final AuthService _authService;
  OtpRequestResponse? _lastRequestResponse;
  OtpVerifyResponse? _lastVerifyResponse;

  @override
  OtpRequestResponse? get lastRequestResponse => _lastRequestResponse;

  @override
  OtpVerifyResponse? get lastVerifyResponse => _lastVerifyResponse;

  /// Normalizes display phone numbers for the GMS backend.
  ///
  /// Pre-seeded Indian accounts are stored as 10-digit strings (e.g. `9876543210`),
  /// while other numbers are passed with `+` and digits (`+14155551234`).
  static String normalizeIdentifier(String input) {
    final trimmed = input.trim();
    if (trimmed.contains('@')) return trimmed;
    final compact = trimmed.replaceAll(RegExp(r'[\s\-()]'), '');
    if (compact.startsWith('+91') && compact.length == 13) {
      return compact.substring(3);
    }
    return compact;
  }

  @override
  Future<String?> sendCode({required String phoneNumber}) async {
    try {
      final identifier = normalizeIdentifier(phoneNumber);
      if (!identifier.contains('@')) {
        final digitsOnly = identifier.replaceAll(RegExp(r'\D'), '');
        if (digitsOnly.length != 10) {
          return 'Please enter a valid 10-digit mobile number.';
        }
      }
      _lastRequestResponse = await _authService.requestOtp(identifier);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Unable to send verification code. Please try again.';
    }
  }

  @override
  Future<String?> verifyCode({
    required String phoneNumber,
    required String code,
  }) async {
    try {
      final identifier = normalizeIdentifier(phoneNumber);
      _lastVerifyResponse = await _authService.verifyOtp(
        identifier: identifier,
        otp: code.trim(),
      );
      return null;
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        return 'Wrong code. Try again.';
      }
      return e.message;
    } catch (_) {
      return 'Unable to verify code. Please try again.';
    }
  }
}
