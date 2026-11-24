import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/app_exception.dart';
import '../../domain/entities/transaction_record.dart';
import 'core_providers.dart';

class HistoryState {
  const HistoryState({
    this.isLoading = false,
    this.items = const [],
    this.page = 0,
    this.totalPages = 0,
    this.totalElements = 0,
    this.onlySuccessful = false,
    this.fechaInicio,
    this.fechaFin,
    this.errorMessage,
  });

  final bool isLoading;
  final List<PurchaseHistoryItem> items;
  final int page;
  final int totalPages;
  final int totalElements;
  final bool onlySuccessful;
  final DateTime? fechaInicio;
  final DateTime? fechaFin;
  final String? errorMessage;

  HistoryState copyWith({
    bool? isLoading,
    List<PurchaseHistoryItem>? items,
    int? page,
    int? totalPages,
    int? totalElements,
    bool? onlySuccessful,
    DateTime? fechaInicio,
    DateTime? fechaFin,
    bool clearDates = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return HistoryState(
      isLoading: isLoading ?? this.isLoading,
      items: items ?? this.items,
      page: page ?? this.page,
      totalPages: totalPages ?? this.totalPages,
      totalElements: totalElements ?? this.totalElements,
      onlySuccessful: onlySuccessful ?? this.onlySuccessful,
      fechaInicio: clearDates ? null : (fechaInicio ?? this.fechaInicio),
      fechaFin: clearDates ? null : (fechaFin ?? this.fechaFin),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class HistoryNotifier extends Notifier<HistoryState> {
  @override
  HistoryState build() => const HistoryState();

  Future<void> loadHistory({int page = 0}) async {
    if (state.isLoading) return;
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final result = await ref.read(paymentRepositoryProvider).obtenerHistorial(
            fechaInicio: _isoDate(state.fechaInicio),
            fechaFin: _isoDate(state.fechaFin),
            estatus: state.onlySuccessful ? 'EXITOSA' : null,
            incluirTodosEstatus: !state.onlySuccessful,
            page: page,
            size: 10,
          );

      state = state.copyWith(
        isLoading: false,
        items: result.contenido,
        page: result.paginaActual,
        totalPages: result.totalPaginas,
        totalElements: result.totalElementos,
      );
    } on AppException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'No fue posible consultar el historial de compras.',
      );
    }
  }

  void toggleOnlySuccessful(bool value) {
    if (state.onlySuccessful == value) return;
    state = state.copyWith(onlySuccessful: value);
    loadHistory(page: 0);
  }

  void setDateRange(DateTime? start, DateTime? end) {
    state = state.copyWith(
      fechaInicio: start,
      fechaFin: end,
      clearDates: start == null && end == null,
    );
    loadHistory(page: 0);
  }

  static String? _isoDate(DateTime? dt) {
    if (dt == null) return null;
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}

final historyProvider = NotifierProvider<HistoryNotifier, HistoryState>(
  HistoryNotifier.new,
);
