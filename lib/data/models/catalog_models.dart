import '../../domain/entities/catalog_product.dart';
import '../../domain/entities/paged_result.dart';

class CatalogModels {
  CatalogModels._();

  static CatalogCategory categoryFromJson(Map<String, dynamic> json) {
    final rawServicios = json['servicios'] as List<dynamic>? ?? const [];
    return CatalogCategory(
      idCatTipoServicio: json['idCatTipoServicio']?.toString() ?? 'Otros',
      totalProductos: (json['totalProductos'] as num?)?.toInt() ?? 0,
      servicios: rawServicios.map((e) => e.toString()).toList(),
    );
  }

  static CatalogProduct productFromJson(Map<String, dynamic> json) {
    return CatalogProduct(
      id: json['id']?.toString() ?? '',
      servicio: json['servicio']?.toString() ?? '',
      nombreProducto: json['nombreProducto']?.toString() ?? '',
      idServicio: json['idServicio']?.toString() ?? '',
      idProducto: json['idProducto']?.toString() ?? '',
      idCatTipoServicio: json['idCatTipoServicio']?.toString() ?? '',
      tipoFront: json['tipoFront']?.toString() ?? '',
      hasDigitoVerificador: json['hasDigitoVerificador']?.toString() ?? '',
      precio: json['precio']?.toString() ?? '0',
      showAyuda: json['showAyuda']?.toString() ?? '',
      tipoReferencia: json['tipoReferencia']?.toString() ?? '',
      legend: json['legend']?.toString() ?? '',
    );
  }

  static PagedResult<CatalogProduct> productPageFromJson(Map<String, dynamic> json) {
    final rawList = json['contenido'] as List<dynamic>? ?? const [];
    return PagedResult<CatalogProduct>(
      contenido: rawList
          .whereType<Map<String, dynamic>>()
          .map(productFromJson)
          .toList(),
      paginaActual: (json['paginaActual'] as num?)?.toInt() ?? 0,
      tamanoPagina: (json['tamanoPagina'] as num?)?.toInt() ?? 18,
      totalElementos: (json['totalElementos'] as num?)?.toInt() ?? 0,
      totalPaginas: (json['totalPaginas'] as num?)?.toInt() ?? 0,
      primera: json['primera'] == true,
      ultima: json['ultima'] == true,
    );
  }
}
