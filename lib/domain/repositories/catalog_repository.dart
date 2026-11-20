import '../entities/catalog_product.dart';
import '../entities/paged_result.dart';

abstract class CatalogRepository {
  Future<List<CatalogCategory>> obtenerCategorias();

  Future<PagedResult<CatalogProduct>> buscarCatalogoPaginado({
    String? categoria,
    String? servicio,
    String? query,
    int page = 0,
    int size = 18,
  });

  Future<CatalogProduct> obtenerDetalleProducto(String idServicio, String idProducto);
}
