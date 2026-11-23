import '../../core/utils/formatters.dart';
import '../../domain/entities/paged_result.dart';
import '../../domain/entities/transaction_record.dart';

class PaymentModels {
  PaymentModels._();

  static Map<String, dynamic> requestToJson(ServicePaymentInput input) {
    return <String, dynamic>{
      if (input.numeroCuenta != null && input.numeroCuenta!.trim().isNotEmpty)
        'numeroCuenta': input.numeroCuenta!.trim(),
      'idServicio': input.idServicio,
      'idProducto': input.idProducto,
      'montoPago': double.parse(input.montoPago.toStringAsFixed(2)),
      if (input.telefono != null && input.telefono!.trim().isNotEmpty)
        'telefono': input.telefono!.trim(),
      if (input.referencia != null && input.referencia!.trim().isNotEmpty)
        'referencia': input.referencia!.trim(),
      'claveIdempotencia': input.claveIdempotencia,
      if (input.canalValidacion != null && input.canalValidacion!.trim().isNotEmpty)
        'canalValidacion': input.canalValidacion!.trim().toUpperCase(),
      if (input.codigoValidacion != null && input.codigoValidacion!.trim().isNotEmpty)
        'codigoValidacion': input.codigoValidacion!.trim(),
    };
  }

  static ServicePaymentResult paymentResultFromJson(Map<String, dynamic> json) {
    return ServicePaymentResult(
      transaccionId: (json['transaccionId'] as num?)?.toInt(),
      upc: json['upc']?.toString() ?? '',
      numeroCuenta: json['numeroCuenta']?.toString(),
      idServicio: (json['idServicio'] as num?)?.toInt() ?? 0,
      nombreServicio: json['nombreServicio']?.toString(),
      idProducto: (json['idProducto'] as num?)?.toInt() ?? 0,
      nombreProducto: json['nombreProducto']?.toString(),
      monto: _toDouble(json['monto']) ?? 0.0,
      saldoDisponible: _toDouble(json['saldoDisponible']),
      telefono: json['telefono']?.toString(),
      referencia: json['referencia']?.toString(),
      estatus: json['estatus']?.toString() ?? '',
      folioProveedor: json['folioProveedor']?.toString(),
      numAutorizacion: json['numAutorizacion']?.toString(),
      mensaje: json['mensaje']?.toString(),
      fechaOperacion: AppFormatters.tryParseBackendDateTime(json['fechaOperacion']),
      respuestaIdempotente: json['respuestaIdempotente'] == true,
    );
  }

  static PurchaseHistoryItem historyItemFromJson(Map<String, dynamic> json) {
    return PurchaseHistoryItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      upc: json['upc']?.toString() ?? '',
      numeroCuenta: json['numeroCuenta']?.toString() ?? '',
      idServicio: (json['idServicio'] as num?)?.toInt() ?? 0,
      nombreServicio: json['nombreServicio']?.toString() ?? '',
      idProducto: (json['idProducto'] as num?)?.toInt() ?? 0,
      nombreProducto: json['nombreProducto']?.toString() ?? '',
      monto: _toDouble(json['monto']) ?? 0.0,
      saldoAnterior: _toDouble(json['saldoAnterior']),
      saldoPosterior: _toDouble(json['saldoPosterior']),
      telefono: json['telefono']?.toString(),
      referencia: json['referencia']?.toString(),
      estatus: json['estatus']?.toString() ?? '',
      folioProveedor: json['folioProveedor']?.toString(),
      numAutorizacion: json['numAutorizacion']?.toString(),
      mensaje: json['mensaje']?.toString(),
      fechaOperacion: AppFormatters.tryParseBackendDateTime(json['fechaOperacion']),
    );
  }

  static PagedResult<PurchaseHistoryItem> historyPageFromJson(Map<String, dynamic> json) {
    final rawList = json['contenido'] as List<dynamic>? ?? const [];
    return PagedResult<PurchaseHistoryItem>(
      contenido: rawList
          .whereType<Map<String, dynamic>>()
          .map(historyItemFromJson)
          .toList(),
      paginaActual: (json['paginaActual'] as num?)?.toInt() ?? 0,
      tamanoPagina: (json['tamanoPagina'] as num?)?.toInt() ?? 10,
      totalElementos: (json['totalElementos'] as num?)?.toInt() ?? 0,
      totalPaginas: (json['totalPaginas'] as num?)?.toInt() ?? 0,
      primera: json['primera'] == true,
      ultima: json['ultima'] == true,
    );
  }

  static double? _toDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }
}
