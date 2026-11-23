import 'package:dio/dio.dart';

import '../../core/config/api_endpoints.dart';
import '../../core/config/app_config.dart';
import '../../core/errors/app_exception.dart';

class PaymentRemoteDataSource {
  PaymentRemoteDataSource(this._dio);

  final Dio _dio;

  Future<String> solicitarOtpCorreoCompra() async {
    try {
      final resp = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.solicitarOtpCompra,
      );
      return resp.data?['mensaje']?.toString() ??
          'Código enviado a tu correo electrónico.';
    } on DioException catch (e) {
      throw AppException.fromDioException(e);
    }
  }

  Future<Map<String, dynamic>> realizarPago({
    required Map<String, dynamic> body,
    required String idempotencyKey,
  }) async {
    try {
      final resp = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.pagosServicio,
        data: body,
        options: Options(
          receiveTimeout: AppConfig.paymentReceiveTimeout,
          headers: <String, dynamic>{'Idempotency-Key': idempotencyKey},
        ),
      );
      return resp.data ?? const <String, dynamic>{};
    } on DioException catch (e) {
      throw AppException.fromDioException(e);
    }
  }

  Future<Map<String, dynamic>> consultarPorUpc(String upc) async {
    try {
      final resp = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.detallePagoUpc(upc),
      );
      return resp.data ?? const <String, dynamic>{};
    } on DioException catch (e) {
      throw AppException.fromDioException(e);
    }
  }

  Future<Map<String, dynamic>> conciliarPorUpc(String upc) async {
    try {
      final resp = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.conciliarPagoUpc(upc),
        options: Options(receiveTimeout: AppConfig.paymentReceiveTimeout),
      );
      return resp.data ?? const <String, dynamic>{};
    } on DioException catch (e) {
      throw AppException.fromDioException(e);
    }
  }

  Future<Map<String, dynamic>> obtenerHistorial({
    String? fechaInicio,
    String? fechaFin,
    String? estatus,
    bool incluirTodosEstatus = false,
    int page = 0,
    int size = 10,
  }) async {
    try {
      final resp = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.historialCompras,
        queryParameters: <String, dynamic>{
          if (fechaInicio != null && fechaInicio.isNotEmpty) 'fechaInicio': fechaInicio,
          if (fechaFin != null && fechaFin.isNotEmpty) 'fechaFin': fechaFin,
          if (estatus != null && estatus.isNotEmpty) 'estatus': estatus,
          'incluirTodosEstatus': incluirTodosEstatus,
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
