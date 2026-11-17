import 'package:dio/dio.dart';

import '../config/app_config.dart';
import '../storage/secure_token_storage.dart';
import 'auth_interceptor.dart';
import 'safe_log_interceptor.dart';

class DioClient {
  DioClient({
    required SecureTokenStorage storage,
    required void Function(String reason) onSessionExpired,
    String? baseUrl,
  }) {
    final baseOptions = BaseOptions(
      baseUrl: baseUrl ?? AppConfig.apiBaseUrl,
      connectTimeout: AppConfig.connectTimeout,
      receiveTimeout: AppConfig.receiveTimeout,
      sendTimeout: AppConfig.connectTimeout,
      headers: const <String, String>{
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
    );

    _refreshDio = Dio(baseOptions);
    _refreshDio.interceptors.add(SafeLogInterceptor());

    _dio = Dio(baseOptions);
    _dio.interceptors.addAll(<Interceptor>[
      AuthInterceptor(
        storage: storage,
        refreshDio: _refreshDio,
        onSessionExpired: onSessionExpired,
      ),
      SafeLogInterceptor(),
    ]);
  }

  late final Dio _dio;
  late final Dio _refreshDio;

  Dio get dio => _dio;
}
