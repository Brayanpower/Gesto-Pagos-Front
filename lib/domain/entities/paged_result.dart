class PagedResult<T> {
  const PagedResult({
    required this.contenido,
    required this.paginaActual,
    required this.tamanoPagina,
    required this.totalElementos,
    required this.totalPaginas,
    required this.primera,
    required this.ultima,
  });

  final List<T> contenido;
  final int paginaActual;
  final int tamanoPagina;
  final int totalElementos;
  final int totalPaginas;
  final bool primera;
  final bool ultima;
}
