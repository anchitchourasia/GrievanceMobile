import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';

import '../core/network/api_client.dart';
import '../models/grievance_models.dart';

class GrievanceService {
  GrievanceService(this._client);

  final ApiClient _client;

  Future<List<Department>> getActiveDepartments() async {
    try {
      final response = await _client.dio.get<List<dynamic>>('/departments');
      return (response.data ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(Department.fromJson)
          .where((d) => d.isActive)
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<List<Category>> getActiveCategories() async {
    try {
      final response = await _client.dio.get<List<dynamic>>('/categories');
      return (response.data ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(Category.fromJson)
          .where((c) => c.isActive)
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<List<Grievance>> getMyGrievances() async {
    try {
      final response = await _client.dio.get<List<dynamic>>('/grievances/my');
      return (response.data ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(Grievance.fromJson)
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<Grievance> getGrievanceById(int id) async {
    try {
      final response =
          await _client.dio.get<Map<String, dynamic>>('/grievances/$id');
      return Grievance.fromJson(response.data ?? const {});
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<Grievance> createGrievance({
    required int categoryId,
    required int departmentId,
    required String title,
    required String description,
    required bool isAnonymous,
    required String language,
    required String priority,
  }) async {
    try {
      final response = await _client.dio.post<Map<String, dynamic>>(
        '/grievances',
        data: {
          'categoryId': categoryId,
          'departmentId': departmentId,
          'title': title.trim(),
          'description': description.trim(),
          'isAnonymous': isAnonymous,
          'language': language,
          'priority': priority,
        },
      );
      return Grievance.fromJson(response.data ?? const {});
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> uploadAttachment({
    required int grievanceId,
    required String filePath,
    required String fileName,
  }) async {
    try {
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(filePath, filename: fileName),
      });
      await _client.dio.post<dynamic>(
        '/grievances/$grievanceId/attachments',
        data: formData,
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<File> downloadAttachment({
    required int grievanceId,
    required int attachmentId,
    required String fileName,
  }) async {
    try {
      final dir = await getTemporaryDirectory();
      final sanitized = fileName.replaceAll(RegExp(r'[^\w.\-]'), '_');
      final targetPath = '${dir.path}/gms_${grievanceId}_${attachmentId}_$sanitized';
      await _client.dio.download(
        '/grievances/$grievanceId/attachments/$attachmentId',
        targetPath,
      );
      return File(targetPath);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> addReply({
    required int grievanceId,
    required String message,
    bool isInternalNote = false,
  }) async {
    try {
      await _client.dio.post<dynamic>(
        '/grievances/$grievanceId/replies',
        data: {
          'message': message.trim(),
          'isInternalNote': isInternalNote,
        },
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}
