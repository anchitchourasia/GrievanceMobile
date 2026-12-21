class AppConfig {
  AppConfig._();

  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://192.168.8.28:8040',
  );

  /// When true, uses [DemoOtpAuthDelegate] (accepts OTP `123456`) without a backend.
  static const bool useDemoOtp = bool.fromEnvironment(
    'USE_DEMO_OTP',
    defaultValue: false,
  );

  static const String apiPrefix = '/api/v1';
  static String get baseApiUrl => '$apiBaseUrl$apiPrefix';

  static const String tokenStorageKey = 'gms_auth_token';
  static const String expiresAtStorageKey = 'gms_auth_expires_at';
  static const String userStorageKey = 'gms_auth_user';
  static const String localeStorageKey = 'gms_app_locale';

  static const int maxAttachmentBytes = 10 * 1024 * 1024; // 10 MB
}
