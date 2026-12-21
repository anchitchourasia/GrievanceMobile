import 'package:dio/dio.dart';

import '../../models/auth_models.dart';
import '../core/network/api_client.dart';

class AuthService {
  AuthService(this._client);

  final ApiClient _client;

  Future<OtpRequestResponse> requestOtp(String identifier) async {
    try {
      final response = await _client.dio.post<Map<String, dynamic>>(
        '/auth/otp/request',
        data: {'identifier': identifier.trim()},
      );
      return OtpRequestResponse.fromJson(response.data ?? const {});
    } on DioException catch (e) {
      throw ApiException.fromDioException(e, isAuthOtpFlow: true);
    }
  }

  Future<OtpVerifyResponse> verifyOtp({
    required String identifier,
    required String otp,
  }) async {
    try {
      final response = await _client.dio.post<Map<String, dynamic>>(
        '/auth/otp/verify',
        data: {
          'identifier': identifier.trim(),
          'otp': otp.trim(),
        },
      );
      return OtpVerifyResponse.fromJson(response.data ?? const {});
    } on DioException catch (e) {
      throw ApiException.fromDioException(e, isAuthOtpFlow: true);
    }
  }

  Future<AuthUser> getMe() async {
    try {
      final response = await _client.dio.get<Map<String, dynamic>>('/auth/me');
      return AuthUser.fromJson(response.data ?? const {});
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}
