class AppConfig {
  AppConfig._();

  // Switch between internal and external server here:
  static const bool useExternalHost = false;

  static const String internalHost = 'http://192.168.9.228:8080/grievance';
  static const String externalHost = 'http://103.85.92.70:8080/grievance';

  static const String _defaultBaseUrl = useExternalHost
      ? externalHost
      : internalHost;

  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: _defaultBaseUrl,
  );

  /// When true, uses [DemoOtpAuthDelegate] (accepts OTP `123456`) without a backend.
  static const bool useDemoOtp = bool.fromEnvironment(
    'USE_DEMO_OTP',
    defaultValue: false,
  );

  static const String apiPrefix = '/api/v1';
  static String get baseApiUrl => '$apiBaseUrl$apiPrefix';

  /// WebSocket STOMP endpoint derived from [apiBaseUrl] (keeps context path like `/grievance`).
  static String get wsUrl {
    final uri = Uri.parse(apiBaseUrl);
    final scheme = uri.scheme == 'https' ? 'wss' : 'ws';
    final basePath = uri.path.endsWith('/')
        ? uri.path.substring(0, uri.path.length - 1)
        : uri.path;
    return uri
        .replace(scheme: scheme, path: '$basePath/ws', query: null)
        .toString();
  }

  static const String tokenStorageKey = 'gms_auth_token';
  static const String expiresAtStorageKey = 'gms_auth_expires_at';
  static const String refreshTokenStorageKey = 'gms_auth_refresh_token';
  static const String refreshExpiresAtStorageKey =
      'gms_auth_refresh_expires_at';
  static const String userStorageKey = 'gms_auth_user';
  static const String localeStorageKey = 'gms_app_locale';

  static const int maxAttachmentBytes = 10 * 1024 * 1024; // 10 MB
}
