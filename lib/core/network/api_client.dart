import 'package:dio/dio.dart';

import '../../models/auth_models.dart';
import '../config/app_config.dart';
import '../storage/secure_session_storage.dart';

class ApiException implements Exception {
  const ApiException({
    required this.message,
    this.statusCode = 0,
    this.isLocked = false,
    this.isRateLimited = false,
  });

  final String message;
  final int statusCode;
  final bool isLocked;
  final bool isRateLimited;

  @override
  String toString() => message;

  static ApiException fromDioException(
    DioException error, {
    bool isAuthOtpFlow = false,
  }) {
    final status = error.response?.statusCode ?? 0;
    final data = error.response?.data;
    String? serverMessage;
    if (data is Map<String, dynamic>) {
      serverMessage = data['message']?.toString() ?? data['error']?.toString();
    }

    if (status == 0 ||
        error.type == DioExceptionType.connectionError ||
        error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout) {
      return ApiException(
        statusCode: 0,
        message:
            'Unable to reach the server. Check that the backend is running at ${AppConfig.apiBaseUrl}.',
      );
    }

    if (isAuthOtpFlow) {
      switch (status) {
        case 400:
          return const ApiException(
            statusCode: 400,
            message: 'Please check your input and try again.',
          );
        case 401:
          return const ApiException(
            statusCode: 401,
            message:
                'Invalid OTP. Please verify the 6-digit code and try again.',
          );
        case 403:
          return const ApiException(
            statusCode: 403,
            message:
                'Your account or company is currently inactive. Please contact support.',
          );
        case 404:
          return ApiException(
            statusCode: 404,
            message: (serverMessage != null && serverMessage.isNotEmpty)
                ? serverMessage
                : "We couldn't find an eligible HEG account for this mobile number. Please double-check the number you entered, or contact the HR team if you need assistance.",
          );
        case 409:
          return ApiException(
            statusCode: 409,
            message: (serverMessage != null && serverMessage.isNotEmpty)
                ? serverMessage
                : 'We found more than one employee record linked to this mobile number. For your security, please reach out to the HR team to update your mobile details and try again.',
          );
        case 423:
          return const ApiException(
            statusCode: 423,
            isLocked: true,
            message:
                'Account is temporarily locked for 15 minutes due to multiple failed attempts.',
          );
        case 429:
          return const ApiException(
            statusCode: 429,
            isRateLimited: true,
            message:
                'Too many requests. Maximum 3 OTP resends per hour or IP rate limit reached.',
          );
      }
    }

    return ApiException(
      statusCode: status,
      isLocked: status == 423,
      isRateLimited: status == 429,
      message: (serverMessage != null && serverMessage.isNotEmpty)
          ? serverMessage
          : 'Request failed with status $status.',
    );
  }
}

class ApiClient {
  ApiClient({
    required SessionStorage sessionStorage,
    void Function()? onUnauthorized,
    void Function(String newToken, AuthUser user)? onTokenRefreshed,
    String Function()? getLanguageCode,
    Dio? dio,
    Dio? refreshDio,
  }) : _sessionStorage = sessionStorage,
       _onUnauthorized = onUnauthorized,
       _onTokenRefreshed = onTokenRefreshed,
       _getLanguageCode = getLanguageCode,
       dio =
           dio ??
           Dio(
             BaseOptions(
               baseUrl: AppConfig.baseApiUrl,
               connectTimeout: const Duration(seconds: 15),
               receiveTimeout: const Duration(seconds: 30),
               headers: {'Accept': 'application/json'},
             ),
           ),
       _refreshDio =
           refreshDio ??
           Dio(
             BaseOptions(
               baseUrl: (dio?.options.baseUrl.isNotEmpty == true)
                   ? dio!.options.baseUrl
                   : AppConfig.baseApiUrl,
               connectTimeout: const Duration(seconds: 15),
               receiveTimeout: const Duration(seconds: 30),
               headers: {'Accept': 'application/json'},
             ),
           ) {
    this.dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final lang = _getLanguageCode?.call();
          if (lang != null && lang.isNotEmpty) {
            options.headers['Accept-Language'] = lang;
          }
          final isAuthBypass = _isAuthBypassPath(options.path);
          if (!isAuthBypass) {
            final shouldRefresh = await _isAccessTokenExpiringSoon();
            String? token;
            if (shouldRefresh) {
              token = await _refreshAccessToken();
            } else {
              token = await _sessionStorage.readToken();
            }
            if (token != null && token.isNotEmpty) {
              options.headers['Authorization'] = 'Bearer $token';
            }
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          final status = error.response?.statusCode;
          final options = error.requestOptions;
          final path = options.path;
          final isAuthBypass = _isAuthBypassPath(path);
          final isMeEndpoint = path == '/auth/me';
          final alreadyRetried = options.extra['retried_after_refresh'] == true;

          if (status == 401 && !isAuthBypass && !alreadyRetried) {
            final newToken = await _refreshAccessToken();
            if (newToken != null && newToken.isNotEmpty) {
              options.headers['Authorization'] = 'Bearer $newToken';
              options.extra['retried_after_refresh'] = true;
              try {
                final retryResponse = await this.dio.fetch<dynamic>(options);
                return handler.resolve(retryResponse);
              } on DioException catch (retryError) {
                return handler.next(retryError);
              }
            }
            if (!isMeEndpoint) {
              await _sessionStorage.clearSession();
              _onUnauthorized?.call();
            }
          }
          handler.next(error);
        },
      ),
    );
  }

  final SessionStorage _sessionStorage;
  final void Function()? _onUnauthorized;
  final void Function(String newToken, AuthUser user)? _onTokenRefreshed;
  final String Function()? _getLanguageCode;
  final Dio dio;
  final Dio _refreshDio;

  /// Single-flight lock so concurrent 401s share one single-use refresh call.
  Future<String?>? _refreshFuture;

  bool _isAuthBypassPath(String path) =>
      path.startsWith('/auth/otp/') ||
      path == '/auth/token/refresh' ||
      path == '/auth/logout';

  Future<bool> _isAccessTokenExpiringSoon() async {
    final token = await _sessionStorage.readToken();
    if (token == null || token.isEmpty) return true;
    final expiresAt = await _sessionStorage.readExpiresAt();
    if (expiresAt == null) return true;
    const bufferMs = 30 * 1000;
    return DateTime.now().millisecondsSinceEpoch >= (expiresAt - bufferMs);
  }

  /// Exposed for startup session restoration; coalesces concurrent calls.
  Future<String?> refreshAccessToken() => _refreshAccessToken();

  Future<String?> _refreshAccessToken() {
    final existing = _refreshFuture;
    if (existing != null) return existing;

    final future = _performRefresh();
    _refreshFuture = future;
    future.whenComplete(() {
      if (identical(_refreshFuture, future)) {
        _refreshFuture = null;
      }
    });
    return future;
  }

  Future<String?> _performRefresh() async {
    final refreshToken = await _sessionStorage.readRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) return null;
    if (await _sessionStorage.isRefreshTokenExpired()) return null;

    try {
      final response = await _refreshDio.post<Map<String, dynamic>>(
        '/auth/token/refresh',
        data: {'refreshToken': refreshToken},
      );
      final data = response.data;
      if (data == null) return null;

      final parsed = OtpVerifyResponse.fromJson(data);
      if (parsed.token.isEmpty) return null;

      await _sessionStorage.saveSession(
        token: parsed.token,
        expiresInMinutes: parsed.expiresInMinutes,
        user: parsed.user,
        refreshToken: parsed.refreshToken,
        refreshExpiresInDays: parsed.refreshExpiresInDays,
      );
      _onTokenRefreshed?.call(parsed.token, parsed.user);
      return parsed.token;
    } on DioException catch (e) {
      final code = e.response?.statusCode ?? 0;
      if (code == 401 || code == 403) {
        await _sessionStorage.clearSession();
        _onUnauthorized?.call();
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}
