import '../entities/auth_session.dart';
import '../entities/paged_result.dart';

abstract class AuthRepository {
  Future<UserSession?> restoreSession();

  Future<AuthOutcome> login({
    required String correo,
    required String password,
    String? codigoTotp,
    bool forzarCierreSesionAnterior = false,
    String? canalMfa,
  });

  Future<AuthOutcome> verificarTotp({
    required String challengeToken,
    required String codigo,
    bool forzarCierreSesionAnterior = false,
  });

  Future<void> enviarOtpCorreo(String challengeToken);

  Future<AuthOutcome> recuperarConCodigoRespaldo({
    required String correo,
    required String password,
    required String codigoRecuperacion,
  });

  Future<AuthOutcome> solicitarRecuperacionCorreo({
    required String correo,
    required String password,
  });

  Future<AuthOutcome> confirmarRecuperacionCorreo({
    required String challengeToken,
    required String codigo,
  });

  Future<ActiveSessionInfo> consultarSesionActiva();

  Future<void> logout();

  Future<void> logoutAll();

  Future<PagedResult<LoginAuditEntry>> consultarAuditoria({
    String? correo,
    int page = 0,
    int size = 20,
  });
}
