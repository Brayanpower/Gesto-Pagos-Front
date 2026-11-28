import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/api_endpoints.dart';
import '../../../core/config/app_config.dart';
import '../../../core/theme/banorte_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../domain/entities/catalog_product.dart';
import '../../providers/catalog_provider.dart';

class CatalogScreen extends ConsumerStatefulWidget {
  const CatalogScreen({super.key});

  @override
  ConsumerState<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends ConsumerState<CatalogScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(catalogProvider.notifier).initialize());
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final catalog = ref.watch(catalogProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1180),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Catálogo de Servicios y Recargas',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  '${catalog.totalElements} productos disponibles',
                  style: const TextStyle(color: BanorteColors.slate, fontSize: 13.5),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _searchCtrl,
                  onChanged: (value) =>
                      ref.read(catalogProvider.notifier).updateSearch(value),
                  decoration: InputDecoration(
                    hintText: 'Buscar por empresa, producto o servicio (ej. Telcel, CFE)...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchCtrl.text.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchCtrl.clear();
                              ref.read(catalogProvider.notifier).updateSearch('');
                            },
                            icon: const Icon(Icons.clear),
                          )
                        : null,
                  ),
                ),
                if (catalog.categories.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 40,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: const Text('Todas'),
                            selected: catalog.selectedCategory == null,
                            onSelected: (_) =>
                                ref.read(catalogProvider.notifier).selectCategory(null),
                          ),
                        ),
                        ...(List<CatalogCategory>.from(catalog.categories)
                              ..sort(CatalogCategory.compareForDisplay))
                            .map(
                          (cat) => Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(cat.displayLabel),
                              selected: catalog.selectedCategory == cat.idCatTipoServicio,
                              onSelected: (_) => ref
                                  .read(catalogProvider.notifier)
                                  .selectCategory(cat.idCatTipoServicio),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Expanded(child: _buildBody(catalog)),
                if (catalog.totalPages > 1) ...[
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      OutlinedButton.icon(
                        onPressed: (!catalog.isLoading && catalog.page > 0)
                            ? () => ref
                                .read(catalogProvider.notifier)
                                .loadCatalog(page: catalog.page - 1)
                            : null,
                        icon: const Icon(Icons.chevron_left),
                        label: const Text('Anterior'),
                      ),
                      const SizedBox(width: 16),
                      Text(
                        'Página ${catalog.page + 1} de ${catalog.totalPages}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(width: 16),
                      OutlinedButton.icon(
                        onPressed: (!catalog.isLoading &&
                                catalog.page + 1 < catalog.totalPages)
                            ? () => ref
                                .read(catalogProvider.notifier)
                                .loadCatalog(page: catalog.page + 1)
                            : null,
                        icon: const Icon(Icons.chevron_right),
                        label: const Text('Siguiente'),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(CatalogState catalog) {
    if (catalog.isLoading && catalog.products.isEmpty) {
      return const AppLoadingView(message: 'Consultando catálogo GestoPago...');
    }

    if (catalog.errorMessage != null && catalog.products.isEmpty) {
      return AppErrorView(
        message: catalog.errorMessage!,
        onRetry: () => ref.read(catalogProvider.notifier).loadCatalog(page: catalog.page),
      );
    }

    if (catalog.products.isEmpty) {
      return const AppEmptyView(
        icon: Icons.storefront_outlined,
        title: 'No se encontraron productos',
        subtitle: 'Prueba cambiando el filtro de búsqueda o categoría.',
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final crossAxisCount = w >= 1000 ? 3 : (w >= 640 ? 2 : 1);
        return GridView.builder(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            mainAxisExtent: 158,
            crossAxisSpacing: 14,
            mainAxisSpacing: 14,
          ),
          itemCount: catalog.products.length,
          itemBuilder: (ctx, idx) {
            final product = catalog.products[idx];
            return _CatalogProductCard(
              product: product,
              onTap: () => context.go(
                '/catalogo/${product.idServicio}/${product.idProducto}',
              ),
            );
          },
        );
      },
    );
  }
}

class _CatalogProductCard extends StatelessWidget {
  const _CatalogProductCard({
    required this.product,
    required this.onTap,
  });

  final CatalogProduct product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final logoUrl =
        '${AppConfig.apiBaseUrl}${ApiEndpoints.gestopagoLogoServicio(product.idServicio)}';
    final letter = product.servicio.isNotEmpty
        ? product.servicio.trim()[0].toUpperCase()
        : 'G';

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.network(
                      logoUrl,
                      width: 44,
                      height: 44,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: BanorteColors.crimsonSoft,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Center(
                          child: Text(
                            letter,
                            style: const TextStyle(
                              color: BanorteColors.crimson,
                              fontWeight: FontWeight.w900,
                              fontSize: 18,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          product.servicio,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: BanorteColors.mutedText,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          product.nombreProducto,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    product.tienePrecioFijo
                        ? AppFormatters.formatMxn(product.precioNumerico)
                        : 'Monto variable',
                    style: const TextStyle(
                      color: BanorteColors.crimson,
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: BanorteColors.surfaceBg,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      product.requiereReferencia ? 'Servicio' : 'Recarga',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: BanorteColors.slate,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
