class ServicePaymentResult {
  const ServicePaymentResult({
    this.transaccionId,
    required this.upc,
    this.numeroCuenta,
    required this.idServicio,
    this.nombreServicio,
    required this.idProducto,
    this.nombreProducto,
    required this.monto,
    this.saldoDisponible,
    this.telefono,
    this.referencia,
    required this.estatus,
    this.folioProveedor,
    this.numAutorizacion,
    this.mensaje,
    this.fechaOperacion,
    this.respuestaIdempotente = false,
  });

  final int? transaccionId;
  final String upc;
  final String? numeroCuenta;
  final int idServicio;
  final String? nombreServicio;
  final int idProducto;
  final String? nombreProducto;
  final double monto;
  final double? saldoDisponible;
  final String? telefono;
  final String? referencia;
  final String estatus;
  final String? folioProveedor;
  final String? numAutorizacion;
  final String? mensaje;
  final DateTime? fechaOperacion;
  final bool respuestaIdempotente;
}

class PurchaseHistoryItem {
  const PurchaseHistoryItem({
    required this.id,
    required this.upc,
    required this.numeroCuenta,
    required this.idServicio,
    required this.nombreServicio,
    required this.idProducto,
    required this.nombreProducto,
    required this.monto,
    this.saldoAnterior,
    this.saldoPosterior,
    this.telefono,
    this.referencia,
    required this.estatus,
    this.folioProveedor,
    this.numAutorizacion,
    this.mensaje,
    this.fechaOperacion,
  });

  final int id;
  final String upc;
  final String numeroCuenta;
  final int idServicio;
  final String nombreServicio;
  final int idProducto;
  final String nombreProducto;
  final double monto;
  final double? saldoAnterior;
  final double? saldoPosterior;
  final String? telefono;
  final String? referencia;
  final String estatus;
  final String? folioProveedor;
  final String? numAutorizacion;
  final String? mensaje;
  final DateTime? fechaOperacion;
}

class ServicePaymentInput {
  const ServicePaymentInput({
    this.numeroCuenta,
    required this.idServicio,
    required this.idProducto,
    required this.montoPago,
    this.telefono,
    this.referencia,
    required this.claveIdempotencia,
    this.canalValidacion,
    this.codigoValidacion,
  });

  final String? numeroCuenta;
  final int idServicio;
  final int idProducto;
  final double montoPago;
  final String? telefono;
  final String? referencia;
  final String claveIdempotencia;
  final String? canalValidacion;
  final String? codigoValidacion;
}
