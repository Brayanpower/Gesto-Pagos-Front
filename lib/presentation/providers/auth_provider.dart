import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/app_exception.dart';
import '../../domain/entities/auth_session.dart';
import 'core_providers.dart';

enum AuthStatus {
  initializing,
  unauthenticated,
  mfaRequired,
  authenticated,
}

class SessionConflictInfo {
  const SessionConflictInfo({
    required this.message,
    this.ipOrigen,
    this.dispositivo,
    this.fechaInicio,
    required this.fromMfaVerify,
  });

  final String message;
  final String? ipOrigen;
  final String? dispositivo;
  final String? fechaInicio;
  final bool fromMfaVerify;
}

class MfaChallengeState {
  const MfaChallengeState({
    required this.challengeToken,
    required this.totpConfiguracionRequerida,
    this.totpSecret,
    this.otpauthUri,
    this.otpCorreoDisponible = true,
    this.otpCorreoEnviado = false,
    this.forzarCierrePendiente = false,
    this.isEmailRecovery = false,
    this.correoUsuario = '',
  });

  final String challengeToken;
  final bool totpConfiguracionRequerida;
  final String? totpSecret;
  final String? otpauthUri;
  final bool otpCorreoDisponible;
  final bool otpCorreoEnviado;
  final bool forzarCierrePendiente;
  final bool isEmailRecovery;
  final String correoUsuario;

  MfaChallengeState copyWith({
    bool? otpCorreoEnviado,
    bool? forzarCierrePendiente,
  }) {
    return MfaChallengeState(
      challengeToken: challengeToken,
      totpConfiguracionRequerida: totpConfiguracionRequerida,
      totpSecret: totpSecret,
      otpauthUri: otpauthUri,
      otpCorreoDisponible: otpCorreoDisponible,
      otpCorreoEnviado: otpCorreoEnviado ?? this.otpCorreoEnviado,
      forzarCierrePendiente: forzarCierrePendiente ?? this.forzarCierrePendiente,
      isEmailRecovery: isEmailRecovery,
      correoUsuario: correoUsuario,
    );
  }
}

class AuthState {
  const AuthState({
    required this.status,
    this.isBusy = false,
    this.session,
    this.mfaChallenge,
    this.errorMessage,
    this.infoMessage,
    this.sessionConflict,
    this.recoveryCodesOnce = const [],
  });

  const AuthState.initializing() : this(status: AuthStatus.initializing);

  final AuthStatus status;
  final bool isBusy;
  final UserSession? session;
  final MfaChallengeState? mfaChallenge;
  final String? errorMessage;
  final String? infoMessage;
  final SessionConflictInfo? sessionConflict;
  final List<String> recoveryCodesOnce;

  AuthState copyWith({
    AuthStatus? status,
    bool? isBusy,
    UserSession? session,
    MfaChallengeState? mfaChallenge,
    String? errorMessage,
    String? infoMessage,
    SessionConflictInfo? sessionConflict,
    List<String>? recoveryCodesOnce,
    bool clearError = false,
    bool clearInfo = false,
    bool clearConflict = false,
    bool clearMfa = false,
    bool clearSession = false,
    bool clearRecoveryCodes = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      isBusy: isBusy ?? this.isBusy,
      session: clearSession ? null : (session ?? this.session),
      mfaChallenge: clearMfa ? null : (mfaChallenge ?? this.mfaChallenge),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      infoMessage: clearInfo ? null : (infoMessage ?? this.infoMessage),
      sessionConflict: clearConflict ? null : (sessionConflict ?? this.sessionConflict),
      recoveryCodesOnce: clearRecoveryCodes ? const [] : (recoveryCodesOnce ?? this.recoveryCodesOnce),
    );
  }
}

class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() {
    Future.microtask(_restore);
    return const AuthState.initializing();
  }

  Future<void> _restore() async {
    try {
      final restored = await ref.read(authRepositoryProvider).restoreSession();
      if (restored != null) {
        state = AuthState(status: AuthStatus.authenticated, session: restored);
      } else {
        state = const AuthState(status: AuthStatus.unauthenticated);
      }
    } catch (_) {
      state = const AuthState(status: AuthStatus.unauthenticated);
    }
  }

  Future<void> login({
    required String correo,
    required String password,
    String? codigoTotp,
    bool forzarCierreSesionAnterior = false,
    String? canalMfa,
  }) async {
    state = state.copyWith(
      isBusy: true,
      clearError: true,
      clearInfo: true,
      clearConflict: true,
    );

    try {
      final outcome = await ref.read(authRepositoryProvider).login(
            correo: correo,
            password: password,
            codigoTotp: codigoTotp,
            forzarCierreSesionAnterior: forzarCierreSesionAnterior,
            canalMfa: canalMfa,
          );
      _applyAuthOutcome(
        outcome,
        correoUsuario: correo.trim().toLowerCase(),
        forzarCierrePendiente: forzarCierreSesionAnterior,
      );
    } on SessionConflictException catch (e) {
      state = state.copyWith(
        isBusy: false,
        sessionConflict: SessionConflictInfo(
          message: e.message,
          ipOrigen: e.ipOrigen,
          dispositivo: e.dispositivo,
          fechaInicio: e.fechaInicio,
          fromMfaVerify: false,
        ),
      );
    } on AppException catch (e) {
      state = state.copyWith(isBusy: false, errorMessage: e.message);
    } catch (_) {
      state = state.copyWith(
        isBusy: false,
        errorMessage: 'Error inesperado al iniciar sesión.',
      );
    }
  }

  Future<void> verificarTotp({
    required String codigo,
    bool forzarCierreSesionAnterior = false,
  }) async {
    final challenge = state.mfaChallenge;
    if (challenge == null) return;

    state = state.copyWith(
      isBusy: true,
      clearError: true,
      clearInfo: true,
      clearConflict: true,
    );

    final effectiveForce = forzarCierreSesionAnterior || challenge.forzarCierrePendiente;
    try {
      final outcome = challenge.isEmailRecovery
          ? await ref.read(authRepositoryProvider).confirmarRecuperacionCorreo(
                challengeToken: challenge.challengeToken,
                codigo: codigo,
              )
          : await ref.read(authRepositoryProvider).verificarTotp(
                challengeToken: challenge.challengeToken,
                codigo: codigo,
                forzarCierreSesionAnterior: effectiveForce,
              );

      _applyAuthOutcome(
        outcome,
        correoUsuario: challenge.correoUsuario,
        forzarCierrePendiente: effectiveForce,
      );
    } on SessionConflictException catch (e) {
      state = state.copyWith(
        isBusy: false,
        sessionConflict: SessionConflictInfo(
          message: e.message,
          ipOrigen: e.ipOrigen,
          dispositivo: e.dispositivo,
          fechaInicio: e.fechaInicio,
          fromMfaVerify: true,
        ),
      );
    } on AppException catch (e) {
      state = state.copyWith(isBusy: false, errorMessage: e.message);
    } catch (_) {
      state = state.copyWith(
        isBusy: false,
        errorMessage: 'No se pudo validar el código de verificación.',
      );
    }
  }

  Future<bool> enviarOtpCorreo() async {
    final challenge = state.mfaChallenge;
    if (challenge == null) return false;

    state = state.copyWith(isBusy: true, clearError: true, clearInfo: true);
    try {
      await ref.read(authRepositoryProvider).enviarOtpCorreo(challenge.challengeToken);
      state = state.copyWith(
        isBusy: false,
        mfaChallenge: challenge.copyWith(otpCorreoEnviado: true),
        infoMessage: 'Código OTP enviado a ${challenge.correoUsuario}. Vigencia de 5 minutos.',
      );
      return true;
    } on AppException catch (e) {
      state = state.copyWith(isBusy: false, errorMessage: e.message);
      return false;
    } catch (_) {
      state = state.copyWith(
        isBusy: false,
        errorMessage: 'No fue posible enviar el código OTP por correo.',
      );
      return false;
    }
  }

  Future<bool> recuperarConCodigoRespaldo({
    required String correo,
    required String password,
    required String codigoRecuperacion,
  }) async {
    state = state.copyWith(isBusy: true, clearError: true, clearInfo: true);
    try {
      final outcome = await ref.read(authRepositoryProvider).recuperarConCodigoRespaldo(
            correo: correo,
            password: password,
            codigoRecuperacion: codigoRecuperacion,
          );
      _applyAuthOutcome(outcome, correoUsuario: correo.trim().toLowerCase());
      return true;
    } on AppException catch (e) {
      state = state.copyWith(isBusy: false, errorMessage: e.message);
      return false;
    } catch (_) {
      state = state.copyWith(
        isBusy: false,
        errorMessage: 'No se pudo procesar la recuperación 2FA.',
      );
      return false;
    }
  }

  Future<bool> solicitarRecuperacionCorreo({
    required String correo,
    required String password,
  }) async {
    state = state.copyWith(isBusy: true, clearError: true, clearInfo: true);
    try {
      final outcome = await ref.read(authRepositoryProvider).solicitarRecuperacionCorreo(
            correo: correo,
            password: password,
          );
      _applyAuthOutcome(
        outcome,
        correoUsuario: correo.trim().toLowerCase(),
        isEmailRecovery: true,
      );
      return true;
    } on AppException catch (e) {
      state = state.copyWith(isBusy: false, errorMessage: e.message);
      return false;
    } catch (_) {
      state = state.copyWith(
        isBusy: false,
        errorMessage: 'No se pudo solicitar el código de recuperación por correo.',
      );
      return false;
    }
  }

  void cancelMfaAndReturnToLogin() {
    state = const AuthState(status: AuthStatus.unauthenticated);
  }

  void clearMessages() {
    state = state.copyWith(clearError: true, clearInfo: true, clearConflict: true);
  }

  void acknowledgeRecoveryCodes() {
    state = state.copyWith(clearRecoveryCodes: true);
  }

  void handleRemoteSessionInvalidated(String reason) {
    if (state.status == AuthStatus.unauthenticated && state.errorMessage == reason) {
      return;
    }
    state = AuthState(
      status: AuthStatus.unauthenticated,
      errorMessage: reason,
    );
  }

  Future<void> logout({bool allDevices = false}) async {
    state = state.copyWith(isBusy: true, clearError: true, clearInfo: true);
    try {
      if (allDevices) {
        await ref.read(authRepositoryProvider).logoutAll();
      } else {
        await ref.read(authRepositoryProvider).logout();
      }
    } finally {
      state = AuthState(
        status: AuthStatus.unauthenticated,
        infoMessage: allDevices
            ? 'Todas tus sesiones activas fueron cerradas correctamente.'
            : 'Sesión cerrada de forma segura.',
      );
    }
  }

  void _applyAuthOutcome(
    AuthOutcome outcome, {
    required String correoUsuario,
    bool forzarCierrePendiente = false,
    bool isEmailRecovery = false,
  }) {
    if (!outcome.requiereTotp && outcome.session != null) {
      state = AuthState(
        status: AuthStatus.authenticated,
        session: outcome.session,
        recoveryCodesOnce: outcome.codigosRecuperacion,
      );
      return;
    }

    state = AuthState(
      status: AuthStatus.mfaRequired,
      mfaChallenge: MfaChallengeState(
        challengeToken: outcome.challengeToken ?? '',
        totpConfiguracionRequerida: outcome.totpConfiguracionRequerida,
        totpSecret: outcome.totpSecret,
        otpauthUri: outcome.otpauthUri,
        otpCorreoDisponible: outcome.otpCorreoDisponible,
        otpCorreoEnviado: outcome.otpCorreoEnviado,
        forzarCierrePendiente: forzarCierrePendiente,
        isEmailRecovery: isEmailRecovery,
        correoUsuario: correoUsuario,
      ),
      infoMessage: outcome.mensaje,
    );
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(AuthNotifier.new);
