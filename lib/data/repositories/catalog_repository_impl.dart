import '../../domain/entities/catalog_product.dart';
import '../../domain/entities/paged_result.dart';
import '../../domain/repositories/catalog_repository.dart';
import '../datasources/catalog_remote_datasource.dart';
import '../models/catalog_models.dart';

class CatalogRepositoryImpl implements CatalogRepository {
  CatalogRepositoryImpl(this._remote);

  final CatalogRemoteDataSource _remote;

  @override
  Future<List<CatalogCategory>> obtenerCategorias() async {
    final rows = await _remote.obtenerCategorias();
    return rows.map(CatalogModels.categoryFromJson).toList();
  }

  @override
  Future<PagedResult<CatalogProduct>> buscarCatalogoPaginado({
    String? categoria,
    String? servicio,
    String? query,
    int page = 0,
    int size = 18,
  }) async {
    final json = await _remote.buscarCatalogoPaginado(
      categoria: categoria,
      servicio: servicio,
      query: query,
      page: page,
      size: size,
    );
    return CatalogModels.productPageFromJson(json);
  }

  @override
  Future<CatalogProduct> obtenerDetalleProducto(
    String idServicio,
    String idProducto,
  ) async {
    final json = await _remote.obtenerDetalleProducto(idServicio, idProducto);
    return CatalogModels.productFromJson(json);
  }
}
