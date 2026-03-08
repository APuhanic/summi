import 'package:common/common.dart';
import 'package:dio/dio.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'api_client.dart';
import 'auth_interceptor.dart';

part 'dio_provider.g.dart';

@Riverpod(keepAlive: true)
Dio dioClient(Ref ref) {
  return Dio(BaseOptions(
    baseUrl: AppConfig.dartFrogUrl,
    connectTimeout: AppConstants.apiTimeout,
    receiveTimeout: AppConstants.apiTimeout,
  ))
    ..interceptors.addAll([
      AuthInterceptor(),
      LogInterceptor(
        requestBody: AppConfig.isDev,
        responseBody: AppConfig.isDev,
      ),
    ]);
}

@Riverpod(keepAlive: true)
ApiClient apiClient(Ref ref) {
  return ApiClient(ref.watch(dioClientProvider));
}
