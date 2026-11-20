class CatalogCategory {
  const CatalogCategory({
    required this.idCatTipoServicio,
    required this.totalProductos,
    required this.servicios,
  });

  static const Map<String, String> _categoryLabels = {
    '1': 'Movistar',
    '2': 'Telcel',
    '3': 'AT&T',
    '4': 'Unefon',
    '5': 'Servicios y hogar',
    '7': 'Gobierno',
    '8': 'Bancos y créditos',
    '9': 'Venta por catálogo',
    '10': 'Tarjetas y pines',
    '11': 'Entretenimiento',
    '12': 'Virgin Mobile',
    '13': 'Recargas móviles',
    '15': 'Agua',
    '16': 'Apuestas',
    '18': 'Transporte y peaje',
    '19': 'Internet hogar',
    '50': 'MoonFlow',
    '60': 'Mercado Pago',
  };

  static const List<String> _preferredOrder = [
    '2',
    '1',
    '3',
    '4',
    '13',
    '5',
    '15',
    '19',
    '10',
    '11',
    '18',
    '8',
    '7',
    '9',
    '12',
    '16',
    '60',
    '50',
  ];

  final String idCatTipoServicio;
  final int totalProductos;
  final List<String> servicios;

  /// Etiqueta legible para mostrar en los filtros del catálogo sin exponer IDs.
  String get displayLabel {
    final key = idCatTipoServicio.trim();
    final mapped = _categoryLabels[key];
    if (mapped != null) return mapped;
    if (RegExp(r'^\d+$').hasMatch(key)) {
      return servicios.isNotEmpty ? servicios.first : 'Otros servicios';
    }
    return key.isNotEmpty ? key : 'Otros servicios';
  }

  /// Orden amigable para mostrar primero las categorías de uso cotidiano.
  static int compareForDisplay(CatalogCategory a, CatalogCategory b) {
    final idxA = _preferredOrder.indexOf(a.idCatTipoServicio.trim());
    final idxB = _preferredOrder.indexOf(b.idCatTipoServicio.trim());
    if (idxA != -1 && idxB != -1) return idxA.compareTo(idxB);
    if (idxA != -1) return -1;
    if (idxB != -1) return 1;
    return a.displayLabel.toLowerCase().compareTo(b.displayLabel.toLowerCase());
  }
}

class CatalogProduct {
  const CatalogProduct({
    required this.id,
    required this.servicio,
    required this.nombreProducto,
    required this.idServicio,
    required this.idProducto,
    required this.idCatTipoServicio,
    required this.tipoFront,
    required this.hasDigitoVerificador,
    required this.precio,
    required this.showAyuda,
    required this.tipoReferencia,
    required this.legend,
  });

  final String id;
  final String servicio;
  final String nombreProducto;
  final String idServicio;
  final String idProducto;
  final String idCatTipoServicio;
  final String tipoFront;
  final String hasDigitoVerificador;
  final String precio;
  final String showAyuda;
  final String tipoReferencia;
  final String legend;

  double get precioNumerico => double.tryParse(precio.trim()) ?? 0.0;
  bool get tienePrecioFijo => precioNumerico > 0;
  bool get requiereReferencia => tipoFront.trim() == '2';
  bool get tieneAyudaImagen =>
      showAyuda.trim() == '1' || showAyuda.trim().toLowerCase() == 'true';
}
