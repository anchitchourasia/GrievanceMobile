import 'package:dio/dio.dart';

import '../core/network/api_client.dart';
import '../models/grievance_models.dart';

class AdminService {
  AdminService(this._client);

  final ApiClient _client;

  Future<AdminDashboardStats> getDashboardStats() async {
    try {
      final response = await _client.dio.get<Map<String, dynamic>>(
        '/admin/dashboard',
      );
      return AdminDashboardStats.fromJson(response.data ?? const {});
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<List<Grievance>> getGrievances({
    String? status,
    int? categoryId,
    int? departmentId,
    bool? overdueOnly,
  }) async {
    try {
      final queryParams = <String, dynamic>{};
      if (status != null && status.isNotEmpty) queryParams['status'] = status;
      if (categoryId != null) queryParams['categoryId'] = categoryId;
      if (departmentId != null) queryParams['departmentId'] = departmentId;
      if (overdueOnly == true) queryParams['overdueOnly'] = true;

      final response = await _client.dio.get<List<dynamic>>(
        '/admin/grievances',
        queryParameters: queryParams,
      );
      return (response.data ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(Grievance.fromJson)
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> assignGrievance({
    required int grievanceId,
    required int departmentId,
    required int assignedToUserId,
    String? reassignmentReason,
  }) async {
    try {
      final data = <String, dynamic>{
        'departmentId': departmentId,
        'assignedToUserId': assignedToUserId,
      };
      if (reassignmentReason != null && reassignmentReason.trim().isNotEmpty) {
        data['reassignmentReason'] = reassignmentReason.trim();
      }
      await _client.dio.patch<dynamic>(
        '/admin/grievances/$grievanceId/assign',
        data: data,
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> updateGrievanceStatus({
    required int grievanceId,
    required String status,
    String? slaDueAt,
    String? resolutionNote,
  }) async {
    try {
      final data = <String, dynamic>{'status': status};
      if (slaDueAt != null && slaDueAt.isNotEmpty) {
        data['slaDueAt'] = slaDueAt;
      }
      if (resolutionNote != null && resolutionNote.trim().isNotEmpty) {
        data['resolutionNote'] = resolutionNote.trim();
      }
      await _client.dio.patch<dynamic>(
        '/admin/grievances/$grievanceId/status',
        data: data,
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<List<Department>> getDepartments() async {
    try {
      final response = await _client.dio.get<List<dynamic>>(
        '/admin/departments',
      );
      return (response.data ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(Department.fromJson)
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> createDepartment(String name) async {
    try {
      await _client.dio.post<dynamic>(
        '/admin/departments',
        data: {'name': name.trim()},
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> toggleDepartmentStatus(int id, bool isActive) async {
    try {
      await _client.dio.patch<dynamic>(
        '/admin/departments/$id/status',
        data: {'isActive': isActive},
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<List<Category>> getCategories() async {
    try {
      final response = await _client.dio.get<List<dynamic>>(
        '/admin/categories',
      );
      return (response.data ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(Category.fromJson)
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> createCategory({
    required String name,
    required int defaultSlaHours,
  }) async {
    try {
      await _client.dio.post<dynamic>(
        '/admin/categories',
        data: {'name': name.trim(), 'defaultSlaHours': defaultSlaHours},
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> toggleCategoryStatus(int id, bool isActive) async {
    try {
      await _client.dio.patch<dynamic>(
        '/admin/categories/$id/status',
        data: {'isActive': isActive},
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<List<ManagedUser>> getCategoryHandlers(int categoryId) async {
    try {
      final response = await _client.dio.get<List<dynamic>>(
        '/admin/categories/$categoryId/handlers',
      );
      return (response.data ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(ManagedUser.fromJson)
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> addCategoryHandler({
    required int categoryId,
    required int userId,
  }) async {
    try {
      await _client.dio.post<dynamic>(
        '/admin/categories/$categoryId/handlers',
        data: {'userId': userId},
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> removeCategoryHandler({
    required int categoryId,
    required int userId,
  }) async {
    try {
      await _client.dio.delete<dynamic>(
        '/admin/categories/$categoryId/handlers/$userId',
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<List<ManagedUser>> getUsers() async {
    try {
      final response = await _client.dio.get<List<dynamic>>('/admin/users');
      return (response.data ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(ManagedUser.fromJson)
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> createUser({
    required String fullName,
    required String email,
    required String mobile,
    required String role,
    int? departmentId,
  }) async {
    try {
      final data = <String, dynamic>{
        'fullName': fullName.trim(),
        'email': email.trim(),
        'mobile': mobile.trim(),
        'role': role,
      };
      if (departmentId != null) {
        data['departmentId'] = departmentId;
      }
      await _client.dio.post<dynamic>('/admin/users', data: data);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> toggleUserStatus(int id, bool isActive) async {
    try {
      await _client.dio.patch<dynamic>(
        '/admin/users/$id/status',
        data: {'isActive': isActive},
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}
