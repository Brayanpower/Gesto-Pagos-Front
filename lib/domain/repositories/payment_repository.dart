import '../entities/paged_result.dart';
import '../entities/transaction_record.dart';

abstract class PaymentRepository {
  Future<String> solicitarOtpCorreoCompra();

  Future<ServicePaymentResult> realizarPago(ServicePaymentInput input);

  Future<ServicePaymentResult> consultarPorUpc(String upc);

  Future<ServicePaymentResult> conciliarPorUpc(String upc);

  Future<PagedResult<PurchaseHistoryItem>> obtenerHistorial({
    String? fechaInicio,
    String? fechaFin,
    String? estatus,
    bool incluirTodosEstatus = false,
    int page = 0,
    int size = 10,
  });
}
