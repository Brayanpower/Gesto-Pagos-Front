import 'package:dio/dio.dart';

import '../../core/config/api_endpoints.dart';
import '../../core/errors/app_exception.dart';

class BankingRemoteDataSource {
  BankingRemoteDataSource(this._dio);

  final Dio _dio;

  Future<List<Map<String, dynamic>>> fetchCatalogList(String path) async {
    try {
      final resp = await _dio.get<List<dynamic>>(path);
      final data = resp.data ?? const [];
      return data.whereType<Map<String, dynamic>>().toList();
    } on DioException catch (e) {
      throw AppException.fromDioException(e);
    }
  }

  Future<Map<String, dynamic>> consultarCodigoPostal(String cp) async {
    try {
      final resp = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.consultarCodigoPostal(cp.trim()),
      );
      return resp.data ?? const <String, dynamic>{};
    } on DioException catch (e) {
      throw AppException.fromDioException(e);
    }
  }

  Future<Map<String, dynamic>> registrarCliente(Map<String, dynamic> body) async {
    try {
      final resp = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.clientes,
        data: body,
      );
      return resp.data ?? const <String, dynamic>{};
    } on DioException catch (e) {
      throw AppException.fromDioException(e);
    }
  }

  Future<Map<String, dynamic>> obtenerMiPerfil() async {
    try {
      final resp = await _dio.get<Map<String, dynamic>>(ApiEndpoints.miPerfil);
      return resp.data ?? const <String, dynamic>{};
    } on DioException catch (e) {
      throw AppException.fromDioException(e);
    }
  }

  Future<Map<String, dynamic>> obtenerMiCuenta() async {
    try {
      final resp = await _dio.get<Map<String, dynamic>>(ApiEndpoints.miCuenta);
      return resp.data ?? const <String, dynamic>{};
    } on DioException catch (e) {
      throw AppException.fromDioException(e);
    }
  }

  Future<List<Map<String, dynamic>>> obtenerCuentasPendientes() async {
    return fetchCatalogList(ApiEndpoints.cuentasPendientes);
  }

  Future<List<Map<String, dynamic>>> obtenerTodasLasCuentas() async {
    return fetchCatalogList(ApiEndpoints.todasLasCuentas);
  }

  Future<List<Map<String, dynamic>>> obtenerTodosLosClientes() async {
    return fetchCatalogList(ApiEndpoints.clientes);
  }

  Future<Map<String, dynamic>> actualizarCliente(
    int clienteId,
    Map<String, dynamic> body,
  ) async {
    try {
      final resp = await _dio.put<Map<String, dynamic>>(
        ApiEndpoints.clientePorId(clienteId),
        data: body,
      );
      return resp.data ?? const <String, dynamic>{};
    } on DioException catch (e) {
      throw AppException.fromDioException(e);
    }
  }

  Future<String> cambiarMiPassword({
    required String passwordActual,
    required String nuevaPassword,
  }) async {
    try {
      final resp = await _dio.put<Map<String, dynamic>>(
        ApiEndpoints.cambiarMiPassword,
        data: <String, dynamic>{
          'passwordActual': passwordActual,
          'nuevaPassword': nuevaPassword,
        },
      );
      return resp.data?['mensaje']?.toString() ??
          'Contraseña actualizada correctamente.';
    } on DioException catch (e) {
      throw AppException.fromDioException(e);
    }
  }

  Future<Map<String, dynamic>> revisarCuenta({
    required String numeroCuenta,
    required String estatus,
    String? observacion,
    double? saldo,
  }) async {
    try {
      final resp = await _dio.put<Map<String, dynamic>>(
        ApiEndpoints.revisarCuenta(numeroCuenta),
        data: <String, dynamic>{
          'estatus': estatus,
          if (observacion != null && observacion.trim().isNotEmpty)
            'observacionRevision': observacion.trim(),
          if (saldo != null) 'saldo': double.parse(saldo.toStringAsFixed(2)),
        },
      );
      return resp.data ?? const <String, dynamic>{};
    } on DioException catch (e) {
      throw AppException.fromDioException(e);
    }
  }

  Future<String> generarPasswordTemporalCliente(int clienteId) async {
    try {
      final resp = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.passwordTemporalCliente(clienteId),
      );
      return resp.data?['mensaje']?.toString() ??
          'Contraseña temporal generada y enviada al correo del cliente.';
    } on DioException catch (e) {
      throw AppException.fromDioException(e);
    }
  }

  Future<String> resetearTotpCliente(int clienteId) async {
    try {
      final resp = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.resetTotpCliente(clienteId),
      );
      return resp.data?['mensaje']?.toString() ??
          '2FA restablecido para el cliente.';
    } on DioException catch (e) {
      throw AppException.fromDioException(e);
    }
  }
}
