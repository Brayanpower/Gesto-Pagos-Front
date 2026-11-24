import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/app_exception.dart';
import '../../domain/entities/catalog_product.dart';
import 'core_providers.dart';

class CatalogState {
  const CatalogState({
    this.isLoading = false,
    this.categories = const [],
    this.products = const [],
    this.selectedCategory,
    this.searchQuery = '',
    this.page = 0,
    this.totalPages = 0,
    this.totalElements = 0,
    this.errorMessage,
  });

  final bool isLoading;
  final List<CatalogCategory> categories;
  final List<CatalogProduct> products;
  final String? selectedCategory;
  final String searchQuery;
  final int page;
  final int totalPages;
  final int totalElements;
  final String? errorMessage;

  CatalogState copyWith({
    bool? isLoading,
    List<CatalogCategory>? categories,
    List<CatalogProduct>? products,
    String? selectedCategory,
    bool clearCategory = false,
    String? searchQuery,
    int? page,
    int? totalPages,
    int? totalElements,
    String? errorMessage,
    bool clearError = false,
  }) {
    return CatalogState(
      isLoading: isLoading ?? this.isLoading,
      categories: categories ?? this.categories,
      products: products ?? this.products,
      selectedCategory: clearCategory ? null : (selectedCategory ?? this.selectedCategory),
      searchQuery: searchQuery ?? this.searchQuery,
      page: page ?? this.page,
      totalPages: totalPages ?? this.totalPages,
      totalElements: totalElements ?? this.totalElements,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class CatalogNotifier extends Notifier<CatalogState> {
  Timer? _debounce;

  @override
  CatalogState build() {
    ref.onDispose(() => _debounce?.cancel());
    return const CatalogState();
  }

  Future<void> initialize() async {
    if (state.products.isNotEmpty || state.isLoading) return;
    await loadCatalog(page: 0);
  }

  Future<void> loadCatalog({int page = 0}) async {
    if (state.isLoading) return;
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final repo = ref.read(catalogRepositoryProvider);
      final categories = state.categories.isNotEmpty
          ? state.categories
          : await repo.obtenerCategorias();

      final result = await repo.buscarCatalogoPaginado(
        categoria: state.selectedCategory,
        query: state.searchQuery,
        page: page,
        size: 18,
      );

      state = state.copyWith(
        isLoading: false,
        categories: categories,
        products: result.contenido,
        page: result.paginaActual,
        totalPages: result.totalPaginas,
        totalElements: result.totalElementos,
      );
    } on AppException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'No fue posible consultar el catálogo de servicios.',
      );
    }
  }

  void selectCategory(String? categoria) {
    final normalized = (categoria != null && categoria.trim().isNotEmpty)
        ? categoria.trim()
        : null;
    if (normalized == state.selectedCategory) return;
    state = state.copyWith(
      selectedCategory: normalized,
      clearCategory: normalized == null,
    );
    loadCatalog(page: 0);
  }

  void updateSearch(String query) {
    state = state.copyWith(searchQuery: query);
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      loadCatalog(page: 0);
    });
  }
}

final catalogProvider = NotifierProvider<CatalogNotifier, CatalogState>(
  CatalogNotifier.new,
);
