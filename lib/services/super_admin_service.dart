import 'package:dio/dio.dart';

import '../core/network/api_client.dart';
import '../models/grievance_models.dart';

class SuperAdminService {
  SuperAdminService(this._client);

  final ApiClient _client;

  Future<List<Company>> getCompanies() async {
    try {
      final response = await _client.dio.get<List<dynamic>>(
        '/super-admin/companies',
      );
      return (response.data ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(Company.fromJson)
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> createCompany({
    required String name,
    required String code,
    required String planType,
    required int maxEmployees,
  }) async {
    try {
      final data = <String, dynamic>{
        'name': name.trim(),
        'code': code.trim().toUpperCase(),
        'planType': planType.trim().toUpperCase(),
        'maxEmployees': maxEmployees,
      };
      await _client.dio.post<dynamic>('/super-admin/companies', data: data);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> toggleCompanyStatus(int id, bool isActive) async {
    try {
      await _client.dio.patch<dynamic>(
        '/super-admin/companies/$id/status',
        data: {'isActive': isActive},
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}
