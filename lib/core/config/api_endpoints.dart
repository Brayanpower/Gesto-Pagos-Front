class ApiEndpoints {
  ApiEndpoints._();

  // Auth & Seguridad
  static const String login = '/auth/login';
  static const String verificarTotp = '/auth/totp/verificar';
  static const String enviarOtpCorreo = '/auth/otp/correo/enviar';
  static const String recuperarTotp = '/auth/totp/recuperar';
  static const String solicitarRecuperacionCorreo = '/auth/totp/recuperar/solicitar-correo';
  static const String confirmarRecuperacionCorreo = '/auth/totp/recuperar/confirmar-correo';
  static const String sesionActiva = '/auth/sesion-activa';
  static const String refresh = '/auth/refresh';
  static const String logout = '/auth/logout';
  static const String logoutAll = '/auth/logout-all';
  static const String auditoria = '/auth/auditoria';

  // Clientes, Cuentas y Administración
  static const String clientes = '/clientes';
  static String clientePorId(int id) => '/clientes/$id';
  static const String miPerfil = '/clientes/mi-perfil';
  static const String miCuenta = '/cuentas/mi-cuenta';
  static const String miSaldo = '/cuentas/mi-cuenta/saldo';
  static const String todasLasCuentas = '/cuentas';
  static const String cuentasPendientes = '/cuentas/pendientes';
  static String revisarCuenta(String numeroCuenta) => '/cuentas/$numeroCuenta/revision';
  static String actualizarCuenta(String numeroCuenta) => '/cuentas/$numeroCuenta';
  static const String cambiarMiPassword = '/usuarios/mi-password';
  static String passwordTemporalCliente(int clienteId) =>
      '/usuarios/cliente/$clienteId/password-temporal';
  static String resetTotpCliente(int clienteId) =>
      '/usuarios/cliente/$clienteId/reset-totp';
  static String resetearTotpUsuario(int usuarioId) => '/usuarios/$usuarioId/reset-totp';

  // Catálogos bancarios (onboarding)
  static const String catalogoGenero = '/catalogos/genero';
  static const String catalogoNacionalidad = '/catalogos/nacionalidad';
  static const String catalogoEstadoCivil = '/catalogos/estado-civil';
  static const String catalogoRangosSueldo = '/catalogos/rangos-sueldo';
  static const String catalogoOcupaciones = '/catalogos/ocupaciones';
  static const String catalogoPais = '/catalogos/pais';
  static String estadosPorPais(int paisId) => '/catalogos/estado/pais/$paisId';
  static String municipiosPorEstado(int estadoId) => '/catalogos/municipio/estado/$estadoId';
  static String coloniasPorMunicipio(int municipioId) => '/catalogos/colonia/municipio/$municipioId';
  static String consultarCodigoPostal(String cp) => '/catalogos/cp/$cp';

  // Catálogo GestoPago & Proxy de Imágenes
  static const String gestopagoCatalogo = '/gestopago/catalogo';
  static const String gestopagoCategorias = '/gestopago/catalogo/categorias';
  static String gestopagoProductoDetalle(String idServicio, String idProducto) =>
      '/gestopago/catalogo/$idServicio/$idProducto';
  static String gestopagoLogoServicio(String idServicio) =>
      '/gestopago/servicios/$idServicio/logo';
  static String gestopagoReferenciaServicio(String idServicio) =>
      '/gestopago/servicios/$idServicio/referencia';

  // Pagos e Historial
  static const String solicitarOtpCompra = '/servicios/pagos/otp-correo';
  static const String pagosServicio = '/servicios/pagos';
  static const String historialCompras = '/servicios/historial';
  static String detallePagoUpc(String upc) => '/servicios/pagos/$upc';
  static String conciliarPagoUpc(String upc) => '/servicios/pagos/$upc/conciliar';
}
