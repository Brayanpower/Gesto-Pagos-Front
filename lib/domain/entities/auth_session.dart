class UserSession {
  const UserSession({
    required this.correo,
    required this.rol,
    required this.nombreCompleto,
    this.clienteId,
    this.expiresInSegundos,
  });

  final String correo;
  final String rol;
  final String nombreCompleto;
  final int? clienteId;
  final int? expiresInSegundos;

  bool get isAdmin => rol == 'ROLE_ADMIN';
  bool get isCliente => rol == 'ROLE_CLIENTE';
}

class AuthOutcome {
  const AuthOutcome({
    required this.requiereTotp,
    required this.totpConfiguracionRequerida,
    this.mensaje,
    this.session,
    this.accessToken,
    this.refreshToken,
    this.challengeToken,
    this.totpSecret,
    this.otpauthUri,
    this.otpCorreoDisponible = false,
    this.otpCorreoEnviado = false,
    this.codigosRecuperacion = const [],
  });

  final bool requiereTotp;
  final bool totpConfiguracionRequerida;
  final String? mensaje;
  final UserSession? session;
  final String? accessToken;
  final String? refreshToken;
  final String? challengeToken;
  final String? totpSecret;
  final String? otpauthUri;
  final bool otpCorreoDisponible;
  final bool otpCorreoEnviado;
  final List<String> codigosRecuperacion;
}

class ActiveSessionInfo {
  const ActiveSessionInfo({
    required this.activa,
    this.correo,
    this.ipOrigen,
    this.userAgent,
    this.fechaInicio,
    this.expiraEn,
    this.tokenVersion,
  });

  final bool activa;
  final String? correo;
  final String? ipOrigen;
  final String? userAgent;
  final DateTime? fechaInicio;
  final DateTime? expiraEn;
  final int? tokenVersion;
}

class LoginAuditEntry {
  const LoginAuditEntry({
    required this.id,
    this.usuarioId,
    required this.correo,
    required this.evento,
    required this.exitoso,
    this.ipOrigen,
    this.userAgent,
    this.detalle,
    this.fechaCreacion,
  });

  final int id;
  final int? usuarioId;
  final String correo;
  final String evento;
  final bool exitoso;
  final String? ipOrigen;
  final String? userAgent;
  final String? detalle;
  final DateTime? fechaCreacion;
}
