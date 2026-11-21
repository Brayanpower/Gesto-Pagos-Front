import '../../core/storage/secure_token_storage.dart';
import '../../domain/entities/auth_session.dart';
import '../../domain/entities/paged_result.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_datasource.dart';
import '../models/auth_models.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({
    required this._remote,
    required this._storage,
  });

  final AuthRemoteDataSource _remote;
  final SecureTokenStorage _storage;

  @override
  Future<UserSession?> restoreSession() async {
    final accessToken = await _storage.getAccessToken();
    final refreshToken = await _storage.getRefreshToken();
    if (accessToken == null ||
        accessToken.isEmpty ||
        refreshToken == null ||
        refreshToken.isEmpty) {
      return null;
    }

    // Valida la sesión en el servidor para confirmar exclusividad de sesión activa.
    try {
      final json = await _remote.consultarSesionActiva();
      final info = AuthModels.activeSessionFromJson(json);
      if (!info.activa) {
        await _storage.clearAll();
        return null;
      }
      final correo = (await _storage.getEmail()) ?? info.correo ?? '';
      final rol = (await _storage.getRole()) ?? 'ROLE_CLIENTE';
      final nombre = (await _storage.getName()) ?? correo;
      final clienteId = await _storage.getClienteId();
      return UserSession(
        correo: correo,
        rol: rol,
        nombreCompleto: nombre,
        clienteId: clienteId,
      );
    } catch (_) {
      await _storage.clearAll();
      return null;
    }
  }

  @override
  Future<AuthOutcome> login({
    required String correo,
    required String password,
    String? codigoTotp,
    bool forzarCierreSesionAnterior = false,
    String? canalMfa,
  }) async {
    final json = await _remote.login(
      correo: correo,
      password: password,
      codigoTotp: codigoTotp,
      forzarCierreSesionAnterior: forzarCierreSesionAnterior,
      canalMfa: canalMfa,
    );
    return _persistIfComplete(AuthModels.outcomeFromJson(json));
  }

  @override
  Future<AuthOutcome> verificarTotp({
    required String challengeToken,
    required String codigo,
    bool forzarCierreSesionAnterior = false,
  }) async {
    final json = await _remote.verificarTotp(
      challengeToken: challengeToken,
      codigo: codigo,
      forzarCierreSesionAnterior: forzarCierreSesionAnterior,
    );
    return _persistIfComplete(AuthModels.outcomeFromJson(json));
  }

  @override
  Future<void> enviarOtpCorreo(String challengeToken) {
    return _remote.enviarOtpCorreo(challengeToken);
  }

  @override
  Future<AuthOutcome> recuperarConCodigoRespaldo({
    required String correo,
    required String password,
    required String codigoRecuperacion,
  }) async {
    final json = await _remote.recuperarConCodigoRespaldo(
      correo: correo,
      password: password,
      codigoRecuperacion: codigoRecuperacion,
    );
    return AuthModels.outcomeFromJson(json);
  }

  @override
  Future<AuthOutcome> solicitarRecuperacionCorreo({
    required String correo,
    required String password,
  }) async {
    final json = await _remote.solicitarRecuperacionCorreo(
      correo: correo,
      password: password,
    );
    return AuthModels.outcomeFromJson(json);
  }

  @override
  Future<AuthOutcome> confirmarRecuperacionCorreo({
    required String challengeToken,
    required String codigo,
  }) async {
    final json = await _remote.confirmarRecuperacionCorreo(
      challengeToken: challengeToken,
      codigo: codigo,
    );
    return AuthModels.outcomeFromJson(json);
  }

  @override
  Future<ActiveSessionInfo> consultarSesionActiva() async {
    final json = await _remote.consultarSesionActiva();
    return AuthModels.activeSessionFromJson(json);
  }

  @override
  Future<void> logout() async {
    final refreshToken = await _storage.getRefreshToken();
    try {
      await _remote.logout(refreshToken: refreshToken);
    } finally {
      await _storage.clearAll();
    }
  }

  @override
  Future<void> logoutAll() async {
    try {
      await _remote.logoutAll();
    } finally {
      await _storage.clearAll();
    }
  }

  @override
  Future<PagedResult<LoginAuditEntry>> consultarAuditoria({
    String? correo,
    int page = 0,
    int size = 20,
  }) async {
    final json = await _remote.consultarAuditoria(
      correo: correo,
      page: page,
      size: size,
    );
    return AuthModels.auditPageFromJson(json);
  }

  Future<AuthOutcome> _persistIfComplete(AuthOutcome outcome) async {
    final session = outcome.session;
    final accessToken = outcome.accessToken;
    final refreshToken = outcome.refreshToken;
    if (!outcome.requiereTotp &&
        session != null &&
        accessToken != null &&
        refreshToken != null) {
      await _storage.saveSession(
        accessToken: accessToken,
        refreshToken: refreshToken,
        correo: session.correo,
        rol: session.rol,
        nombreCompleto: session.nombreCompleto,
        clienteId: session.clienteId,
      );
    }
    return outcome;
  }
}
