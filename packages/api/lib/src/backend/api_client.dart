import 'package:dio/dio.dart';

class ApiClient {
  const ApiClient(this._dio);
  final Dio _dio;

  Future<List<T>> getList<T>(
    String path, {
    required T Function(Map<String, dynamic>) fromJson,
    Map<String, dynamic>? queryParameters,
  }) async {
    final response = await _dio.get<List<dynamic>>(path, queryParameters: queryParameters);
    return (response.data as List).map((item) => fromJson(item as Map<String, dynamic>)).toList();
  }

  Future<T> getOne<T>(
    String path, {
    required T Function(Map<String, dynamic>) fromJson,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(path);
    return fromJson(response.data!);
  }

  Future<void> post(String path, {required Map<String, dynamic> data}) async {
    await _dio.post<void>(path, data: data);
  }

  Future<void> put(String path, {required Map<String, dynamic> data}) async {
    await _dio.put<void>(path, data: data);
  }

  Future<void> delete(String path) async {
    await _dio.delete<void>(path);
  }
}
