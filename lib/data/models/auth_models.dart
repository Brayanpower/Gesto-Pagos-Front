import '../../core/utils/formatters.dart';
import '../../domain/entities/auth_session.dart';
import '../../domain/entities/paged_result.dart';

class AuthModels {
  AuthModels._();

  static AuthOutcome outcomeFromJson(Map<String, dynamic> json) {
    final requiereTotp = json['requiereTotp'] == true;
    final token = json['token']?.toString();
    final refreshToken = json['refreshToken']?.toString();
    final correo = json['correo']?.toString() ?? '';
    final rol = json['rol']?.toString() ?? 'ROLE_CLIENTE';
    final nombre = json['nombreCompleto']?.toString() ?? correo;
    final rawClienteId = json['clienteId'];
    final clienteId = rawClienteId is num ? rawClienteId.toInt() : null;
    final rawExpires = json['expiresInSegundos'];
    final expiresIn = rawExpires is num ? rawExpires.toInt() : null;

    UserSession? session;
    if (!requiereTotp && token != null && token.isNotEmpty) {
      session = UserSession(
        correo: correo,
        rol: rol,
        nombreCompleto: nombre,
        clienteId: clienteId,
        expiresInSegundos: expiresIn,
      );
    }

    final rawCodes = json['codigosRecuperacion'];
    final codigos = rawCodes is List
        ? rawCodes.map((e) => e.toString()).toList()
        : const <String>[];

    return AuthOutcome(
      requiereTotp: requiereTotp,
      totpConfiguracionRequerida: json['totpConfiguracionRequerida'] == true,
      mensaje: json['mensaje']?.toString(),
      session: session,
      accessToken: token,
      refreshToken: refreshToken,
      challengeToken: json['challengeToken']?.toString(),
      totpSecret: json['totpSecret']?.toString(),
      otpauthUri: json['otpauthUri']?.toString(),
      otpCorreoDisponible: json['otpCorreoDisponible'] == true,
      otpCorreoEnviado: json['otpCorreoEnviado'] == true,
      codigosRecuperacion: codigos,
    );
  }

  static ActiveSessionInfo activeSessionFromJson(Map<String, dynamic> json) {
    final rawVer = json['tokenVersion'];
    return ActiveSessionInfo(
      activa: json['activa'] == true,
      correo: json['correo']?.toString(),
      ipOrigen: json['ipOrigen']?.toString(),
      userAgent: json['userAgent']?.toString(),
      fechaInicio: AppFormatters.tryParseBackendDateTime(json['fechaInicio']),
      expiraEn: AppFormatters.tryParseBackendDateTime(json['expiraEn']),
      tokenVersion: rawVer is num ? rawVer.toInt() : null,
    );
  }

  static LoginAuditEntry auditEntryFromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final rawUid = json['usuarioId'];
    return LoginAuditEntry(
      id: rawId is num ? rawId.toInt() : 0,
      usuarioId: rawUid is num ? rawUid.toInt() : null,
      correo: json['correo']?.toString() ?? '',
      evento: json['evento']?.toString() ?? '',
      exitoso: json['exitoso'] == true,
      ipOrigen: json['ipOrigen']?.toString(),
      userAgent: json['userAgent']?.toString(),
      detalle: json['detalle']?.toString(),
      fechaCreacion: AppFormatters.tryParseBackendDateTime(json['fechaCreacion']),
    );
  }

  static PagedResult<LoginAuditEntry> auditPageFromJson(Map<String, dynamic> json) {
    final rawList = json['contenido'] as List<dynamic>? ?? const [];
    return PagedResult<LoginAuditEntry>(
      contenido: rawList
          .whereType<Map<String, dynamic>>()
          .map(auditEntryFromJson)
          .toList(),
      paginaActual: (json['paginaActual'] as num?)?.toInt() ?? 0,
      tamanoPagina: (json['tamanoPagina'] as num?)?.toInt() ?? 20,
      totalElementos: (json['totalElementos'] as num?)?.toInt() ?? 0,
      totalPaginas: (json['totalPaginas'] as num?)?.toInt() ?? 0,
      primera: json['primera'] == true,
      ultima: json['ultima'] == true,
    );
  }
}
