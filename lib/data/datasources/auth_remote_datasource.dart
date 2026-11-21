import 'package:dio/dio.dart';

import '../../core/config/api_endpoints.dart';
import '../../core/errors/app_exception.dart';

class AuthRemoteDataSource {
  AuthRemoteDataSource(this._dio);

  final Dio _dio;

  Future<Map<String, dynamic>> login({
    required String correo,
    required String password,
    String? codigoTotp,
    bool forzarCierreSesionAnterior = false,
    String? canalMfa,
  }) async {
    try {
      final resp = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.login,
        data: <String, dynamic>{
          'correo': correo.trim().toLowerCase(),
          'password': password,
          if (codigoTotp != null && codigoTotp.trim().isNotEmpty)
            'codigoTotp': codigoTotp.trim(),
          if (forzarCierreSesionAnterior) 'forzarCierreSesionAnterior': true,
          if (canalMfa != null && canalMfa.trim().isNotEmpty)
            'canalMfa': canalMfa.trim().toUpperCase(),
        },
      );
      return resp.data ?? const <String, dynamic>{};
    } on DioException catch (e) {
      throw AppException.fromDioException(e);
    }
  }

  Future<Map<String, dynamic>> verificarTotp({
    required String challengeToken,
    required String codigo,
    bool forzarCierreSesionAnterior = false,
  }) async {
    try {
      final resp = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.verificarTotp,
        data: <String, dynamic>{
          'challengeToken': challengeToken,
          'codigo': codigo.trim(),
          if (forzarCierreSesionAnterior) 'forzarCierreSesionAnterior': true,
        },
      );
      return resp.data ?? const <String, dynamic>{};
    } on DioException catch (e) {
      throw AppException.fromDioException(e);
    }
  }

  Future<void> enviarOtpCorreo(String challengeToken) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.enviarOtpCorreo,
        data: <String, dynamic>{'challengeToken': challengeToken},
      );
    } on DioException catch (e) {
      throw AppException.fromDioException(e);
    }
  }

  Future<Map<String, dynamic>> recuperarConCodigoRespaldo({
    required String correo,
    required String password,
    required String codigoRecuperacion,
  }) async {
    try {
      final resp = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.recuperarTotp,
        data: <String, dynamic>{
          'correo': correo.trim().toLowerCase(),
          'password': password,
          'codigoRecuperacion': codigoRecuperacion.trim().toUpperCase(),
        },
      );
      return resp.data ?? const <String, dynamic>{};
    } on DioException catch (e) {
      throw AppException.fromDioException(e);
    }
  }

  Future<Map<String, dynamic>> solicitarRecuperacionCorreo({
    required String correo,
    required String password,
  }) async {
    try {
      final resp = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.solicitarRecuperacionCorreo,
        data: <String, dynamic>{
          'correo': correo.trim().toLowerCase(),
          'password': password,
        },
      );
      return resp.data ?? const <String, dynamic>{};
    } on DioException catch (e) {
      throw AppException.fromDioException(e);
    }
  }

  Future<Map<String, dynamic>> confirmarRecuperacionCorreo({
    required String challengeToken,
    required String codigo,
  }) async {
    try {
      final resp = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.confirmarRecuperacionCorreo,
        data: <String, dynamic>{
          'challengeToken': challengeToken,
          'codigo': codigo.trim(),
        },
      );
      return resp.data ?? const <String, dynamic>{};
    } on DioException catch (e) {
      throw AppException.fromDioException(e);
    }
  }

  Future<Map<String, dynamic>> consultarSesionActiva() async {
    try {
      final resp = await _dio.get<Map<String, dynamic>>(ApiEndpoints.sesionActiva);
      return resp.data ?? const <String, dynamic>{};
    } on DioException catch (e) {
      throw AppException.fromDioException(e);
    }
  }

  Future<void> logout({String? refreshToken}) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.logout,
        data: (refreshToken != null && refreshToken.isNotEmpty)
            ? <String, dynamic>{'refreshToken': refreshToken}
            : null,
      );
    } on DioException catch (e) {
      throw AppException.fromDioException(e);
    }
  }

  Future<void> logoutAll() async {
    try {
      await _dio.post<Map<String, dynamic>>(ApiEndpoints.logoutAll);
    } on DioException catch (e) {
      throw AppException.fromDioException(e);
    }
  }

  Future<Map<String, dynamic>> consultarAuditoria({
    String? correo,
    int page = 0,
    int size = 20,
  }) async {
    try {
      final resp = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.auditoria,
        queryParameters: <String, dynamic>{
          if (correo != null && correo.trim().isNotEmpty) 'correo': correo.trim(),
          'page': page,
          'size': size,
        },
      );
      return resp.data ?? const <String, dynamic>{};
    } on DioException catch (e) {
      throw AppException.fromDioException(e);
    }
  }
}
