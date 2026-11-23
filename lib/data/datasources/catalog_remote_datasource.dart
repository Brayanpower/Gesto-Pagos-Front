import 'package:dio/dio.dart';

import '../../core/config/api_endpoints.dart';
import '../../core/errors/app_exception.dart';

class CatalogRemoteDataSource {
  CatalogRemoteDataSource(this._dio);

  final Dio _dio;

  Future<List<Map<String, dynamic>>> obtenerCategorias() async {
    try {
      final resp = await _dio.get<List<dynamic>>(ApiEndpoints.gestopagoCategorias);
      final data = resp.data ?? const [];
      return data.whereType<Map<String, dynamic>>().toList();
    } on DioException catch (e) {
      throw AppException.fromDioException(e);
    }
  }

  Future<Map<String, dynamic>> buscarCatalogoPaginado({
    String? categoria,
    String? servicio,
    String? query,
    int page = 0,
    int size = 18,
  }) async {
    try {
      final resp = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.gestopagoCatalogo,
        queryParameters: <String, dynamic>{
          if (categoria != null && categoria.trim().isNotEmpty)
            'categoria': categoria.trim(),
          if (servicio != null && servicio.trim().isNotEmpty)
            'servicio': servicio.trim(),
          if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
          'page': page,
          'size': size,
        },
      );
      return resp.data ?? const <String, dynamic>{};
    } on DioException catch (e) {
      throw AppException.fromDioException(e);
    }
  }

  Future<Map<String, dynamic>> obtenerDetalleProducto(
    String idServicio,
    String idProducto,
  ) async {
    try {
      final resp = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.gestopagoProductoDetalle(idServicio, idProducto),
      );
      return resp.data ?? const <String, dynamic>{};
    } on DioException catch (e) {
      throw AppException.fromDioException(e);
    }
  }
}
