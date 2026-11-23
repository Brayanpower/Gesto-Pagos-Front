import '../../domain/entities/paged_result.dart';
import '../../domain/entities/transaction_record.dart';
import '../../domain/repositories/payment_repository.dart';
import '../datasources/payment_remote_datasource.dart';
import '../models/payment_models.dart';

class PaymentRepositoryImpl implements PaymentRepository {
  PaymentRepositoryImpl(this._remote);

  final PaymentRemoteDataSource _remote;

  @override
  Future<String> solicitarOtpCorreoCompra() {
    return _remote.solicitarOtpCorreoCompra();
  }

  @override
  Future<ServicePaymentResult> realizarPago(ServicePaymentInput input) async {
    final json = await _remote.realizarPago(
      body: PaymentModels.requestToJson(input),
      idempotencyKey: input.claveIdempotencia,
    );
    return PaymentModels.paymentResultFromJson(json);
  }

  @override
  Future<ServicePaymentResult> consultarPorUpc(String upc) async {
    final json = await _remote.consultarPorUpc(upc);
    return PaymentModels.paymentResultFromJson(json);
  }

  @override
  Future<ServicePaymentResult> conciliarPorUpc(String upc) async {
    final json = await _remote.conciliarPorUpc(upc);
    return PaymentModels.paymentResultFromJson(json);
  }

  @override
  Future<PagedResult<PurchaseHistoryItem>> obtenerHistorial({
    String? fechaInicio,
    String? fechaFin,
    String? estatus,
    bool incluirTodosEstatus = false,
    int page = 0,
    int size = 10,
  }) async {
    final json = await _remote.obtenerHistorial(
      fechaInicio: fechaInicio,
      fechaFin: fechaFin,
      estatus: estatus,
      incluirTodosEstatus: incluirTodosEstatus,
      page: page,
      size: size,
    );
    return PaymentModels.historyPageFromJson(json);
  }
}
