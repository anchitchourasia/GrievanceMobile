import 'package:dio/dio.dart';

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
          return const ApiException(
            statusCode: 404,
            message:
                'No registered user found for that mobile number or email.',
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
    String Function()? getLanguageCode,
    Dio? dio,
  }) : _sessionStorage = sessionStorage,
       _onUnauthorized = onUnauthorized,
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
           ) {
    this.dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final lang = _getLanguageCode?.call();
          if (lang != null && lang.isNotEmpty) {
            options.headers['Accept-Language'] = lang;
          }
          final isOtpEndpoint = options.path.startsWith('/auth/otp/');
          if (!isOtpEndpoint) {
            final expired = await _sessionStorage.isTokenExpired();
            if (!expired) {
              final token = await _sessionStorage.readToken();
              if (token != null && token.isNotEmpty) {
                options.headers['Authorization'] = 'Bearer $token';
              }
            }
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          final status = error.response?.statusCode;
          final path = error.requestOptions.path;
          final isOtpEndpoint = path.startsWith('/auth/otp/');
          final isMeEndpoint = path == '/auth/me';

          if (status == 401 && !isOtpEndpoint && !isMeEndpoint) {
            await _sessionStorage.clearSession();
            _onUnauthorized?.call();
          }
          handler.next(error);
        },
      ),
    );
  }

  final SessionStorage _sessionStorage;
  final void Function()? _onUnauthorized;
  final String Function()? _getLanguageCode;
  final Dio dio;
}
