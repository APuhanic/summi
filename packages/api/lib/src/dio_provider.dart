import 'package:common/common.dart';
import 'package:dio/dio.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'dio_provider.g.dart';

@Riverpod(keepAlive: true)
Dio dioClient(Ref ref) {
  return Dio(BaseOptions(
    baseUrl: AppConfig.dartFrogUrl,
    connectTimeout: AppConstants.apiTimeout,
    receiveTimeout: AppConstants.apiTimeout,
  ))
    ..interceptors.add(LogInterceptor(
      requestBody: AppConfig.isDev,
      responseBody: AppConfig.isDev,
    ));
}
