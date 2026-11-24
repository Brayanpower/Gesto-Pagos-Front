import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/app_exception.dart';
import '../../domain/entities/account_profile.dart';
import '../../domain/entities/auth_session.dart';
import '../../domain/entities/paged_result.dart';
import 'auth_provider.dart';
import 'core_providers.dart';

class BankingState {
  const BankingState({
    this.isLoading = false,
    this.isActionLoading = false,
    this.profile,
    this.cuenta,
    this.activeSession,
    this.pendingAccounts = const [],
    this.allAccounts = const [],
    this.allClients = const [],
    this.auditPage,
    this.errorMessage,
    this.actionMessage,
  });

  final bool isLoading;
  final bool isActionLoading;
  final ClienteProfile? profile;
  final CuentaAhorro? cuenta;
  final ActiveSessionInfo? activeSession;
  final List<CuentaAhorro> pendingAccounts;
  final List<CuentaAhorro> allAccounts;
  final List<ClienteProfile> allClients;
  final PagedResult<LoginAuditEntry>? auditPage;
  final String? errorMessage;
  final String? actionMessage;

  BankingState copyWith({
    bool? isLoading,
    bool? isActionLoading,
    ClienteProfile? profile,
    CuentaAhorro? cuenta,
    ActiveSessionInfo? activeSession,
    List<CuentaAhorro>? pendingAccounts,
    List<CuentaAhorro>? allAccounts,
    List<ClienteProfile>? allClients,
    PagedResult<LoginAuditEntry>? auditPage,
    String? errorMessage,
    String? actionMessage,
    bool clearError = false,
    bool clearActionMessage = false,
  }) {
    return BankingState(
      isLoading: isLoading ?? this.isLoading,
      isActionLoading: isActionLoading ?? this.isActionLoading,
      profile: profile ?? this.profile,
      cuenta: cuenta ?? this.cuenta,
      activeSession: activeSession ?? this.activeSession,
      pendingAccounts: pendingAccounts ?? this.pendingAccounts,
      allAccounts: allAccounts ?? this.allAccounts,
      allClients: allClients ?? this.allClients,
      auditPage: auditPage ?? this.auditPage,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      actionMessage: clearActionMessage ? null : (actionMessage ?? this.actionMessage),
    );
  }
}

class BankingNotifier extends Notifier<BankingState> {
  @override
  BankingState build() => const BankingState();

  void clearMessages() {
    state = state.copyWith(clearError: true, clearActionMessage: true);
  }

  Future<void> loadDashboard() async {
    final session = ref.read(authProvider).session;
    if (session == null || state.isLoading) return;

    state = state.copyWith(isLoading: true, clearError: true, clearActionMessage: true);
    try {
      if (session.isAdmin) {
        final pendingFuture = ref.read(bankingRepositoryProvider).obtenerCuentasPendientes();
        final allAccountsFuture = ref.read(bankingRepositoryProvider).obtenerTodasLasCuentas();
        final allClientsFuture = ref.read(bankingRepositoryProvider).obtenerTodosLosClientes();
        final auditFuture = ref.read(authRepositoryProvider).consultarAuditoria(page: 0, size: 15);
        final activeFuture = ref.read(authRepositoryProvider).consultarSesionActiva();
        final results = await Future.wait<dynamic>([
          pendingFuture,
          allAccountsFuture,
          allClientsFuture,
          auditFuture,
          activeFuture,
        ]);
        state = state.copyWith(
          isLoading: false,
          pendingAccounts: results[0] as List<CuentaAhorro>,
          allAccounts: results[1] as List<CuentaAhorro>,
          allClients: results[2] as List<ClienteProfile>,
          auditPage: results[3] as PagedResult<LoginAuditEntry>,
          activeSession: results[4] as ActiveSessionInfo,
        );
      } else {
        final perfilFuture = ref.read(bankingRepositoryProvider).obtenerMiPerfil();
        final cuentaFuture = ref.read(bankingRepositoryProvider).obtenerMiCuenta();
        final activeFuture = ref.read(authRepositoryProvider).consultarSesionActiva();
        final results = await Future.wait<dynamic>([perfilFuture, cuentaFuture, activeFuture]);
        state = state.copyWith(
          isLoading: false,
          profile: results[0] as ClienteProfile,
          cuenta: results[1] as CuentaAhorro,
          activeSession: results[2] as ActiveSessionInfo,
        );
      }
    } on AppException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'No fue posible cargar la información de tu cuenta.',
      );
    }
  }

  Future<void> refreshBalance() async {
    final session = ref.read(authProvider).session;
    if (session == null || session.isAdmin) return;
    try {
      final cuenta = await ref.read(bankingRepositoryProvider).obtenerMiCuenta();
      state = state.copyWith(cuenta: cuenta);
    } catch (_) {
      // Silencioso en actualización secundaria tras pago.
    }
  }

  Future<void> refreshActiveSession() async {
    try {
      final info = await ref.read(authRepositoryProvider).consultarSesionActiva();
      state = state.copyWith(activeSession: info);
    } on AppException catch (e) {
      state = state.copyWith(errorMessage: e.message);
    }
  }

  Future<bool> actualizarPerfilPropio({
    required int clienteId,
    required Map<String, dynamic> data,
  }) async {
    if (state.isActionLoading) return false;
    state = state.copyWith(
      isActionLoading: true,
      clearError: true,
      clearActionMessage: true,
    );
    try {
      final updated = await ref
          .read(bankingRepositoryProvider)
          .actualizarCliente(clienteId, data);
      state = state.copyWith(
        isActionLoading: false,
        profile: updated,
        actionMessage: 'Tus datos personales fueron actualizados correctamente.',
      );
      return true;
    } on ValidationException catch (e) {
      final detail = e.fieldErrors.values.isNotEmpty
          ? e.fieldErrors.values.first
          : e.message;
      state = state.copyWith(isActionLoading: false, errorMessage: detail);
      return false;
    } on AppException catch (e) {
      state = state.copyWith(isActionLoading: false, errorMessage: e.message);
      return false;
    }
  }

  Future<bool> cambiarMiPassword({
    required String passwordActual,
    required String nuevaPassword,
  }) async {
    if (state.isActionLoading) return false;
    state = state.copyWith(
      isActionLoading: true,
      clearError: true,
      clearActionMessage: true,
    );
    try {
      final msg = await ref.read(bankingRepositoryProvider).cambiarMiPassword(
            passwordActual: passwordActual,
            nuevaPassword: nuevaPassword,
          );
      state = state.copyWith(isActionLoading: false, actionMessage: msg);
      return true;
    } on ValidationException catch (e) {
      final detail = e.fieldErrors.values.isNotEmpty
          ? e.fieldErrors.values.first
          : e.message;
      state = state.copyWith(isActionLoading: false, errorMessage: detail);
      return false;
    } on AppException catch (e) {
      state = state.copyWith(isActionLoading: false, errorMessage: e.message);
      return false;
    }
  }

  Future<bool> revisarCuenta({
    required String numeroCuenta,
    required String estatus,
    String? observacion,
    double? saldo,
  }) async {
    if (state.isActionLoading) return false;
    state = state.copyWith(
      isActionLoading: true,
      clearError: true,
      clearActionMessage: true,
    );
    try {
      await ref.read(bankingRepositoryProvider).revisarCuenta(
            numeroCuenta: numeroCuenta,
            estatus: estatus,
            observacion: observacion,
            saldo: saldo,
          );
      final results = await Future.wait<dynamic>([
        ref.read(bankingRepositoryProvider).obtenerCuentasPendientes(),
        ref.read(bankingRepositoryProvider).obtenerTodasLasCuentas(),
      ]);
      state = state.copyWith(
        isActionLoading: false,
        pendingAccounts: results[0] as List<CuentaAhorro>,
        allAccounts: results[1] as List<CuentaAhorro>,
        actionMessage: 'Cuenta $numeroCuenta actualizada ($estatus).',
      );
      return true;
    } on ValidationException catch (e) {
      final detail = e.fieldErrors.values.isNotEmpty
          ? e.fieldErrors.values.first
          : e.message;
      state = state.copyWith(isActionLoading: false, errorMessage: detail);
      return false;
    } on AppException catch (e) {
      state = state.copyWith(isActionLoading: false, errorMessage: e.message);
      return false;
    }
  }

  Future<bool> actualizarClienteAdmin({
    required int clienteId,
    required Map<String, dynamic> data,
  }) async {
    if (state.isActionLoading) return false;
    state = state.copyWith(
      isActionLoading: true,
      clearError: true,
      clearActionMessage: true,
    );
    try {
      final updated = await ref
          .read(bankingRepositoryProvider)
          .actualizarCliente(clienteId, data);
      final results = await Future.wait<dynamic>([
        ref.read(bankingRepositoryProvider).obtenerTodosLosClientes(),
        ref.read(bankingRepositoryProvider).obtenerTodasLasCuentas(),
      ]);
      state = state.copyWith(
        isActionLoading: false,
        allClients: results[0] as List<ClienteProfile>,
        allAccounts: results[1] as List<CuentaAhorro>,
        actionMessage: 'Datos de ${updated.nombreCompleto} actualizados correctamente.',
      );
      return true;
    } on ValidationException catch (e) {
      final detail = e.fieldErrors.values.isNotEmpty
          ? e.fieldErrors.values.first
          : e.message;
      state = state.copyWith(isActionLoading: false, errorMessage: detail);
      return false;
    } on AppException catch (e) {
      state = state.copyWith(isActionLoading: false, errorMessage: e.message);
      return false;
    }
  }

  Future<bool> generarPasswordTemporalCliente(int clienteId) async {
    if (state.isActionLoading) return false;
    state = state.copyWith(
      isActionLoading: true,
      clearError: true,
      clearActionMessage: true,
    );
    try {
      final msg = await ref
          .read(bankingRepositoryProvider)
          .generarPasswordTemporalCliente(clienteId);
      state = state.copyWith(isActionLoading: false, actionMessage: msg);
      return true;
    } on AppException catch (e) {
      state = state.copyWith(isActionLoading: false, errorMessage: e.message);
      return false;
    }
  }

  Future<bool> resetearTotpCliente(int clienteId) async {
    if (state.isActionLoading) return false;
    state = state.copyWith(
      isActionLoading: true,
      clearError: true,
      clearActionMessage: true,
    );
    try {
      final msg =
          await ref.read(bankingRepositoryProvider).resetearTotpCliente(clienteId);
      state = state.copyWith(isActionLoading: false, actionMessage: msg);
      return true;
    } on AppException catch (e) {
      state = state.copyWith(isActionLoading: false, errorMessage: e.message);
      return false;
    }
  }

  Future<void> loadAuditPage(int page, {String? correo}) async {
    try {
      final audit = await ref.read(authRepositoryProvider).consultarAuditoria(
            correo: correo,
            page: page,
            size: 15,
          );
      state = state.copyWith(auditPage: audit);
    } on AppException catch (e) {
      state = state.copyWith(errorMessage: e.message);
    }
  }
}

final bankingProvider = NotifierProvider<BankingNotifier, BankingState>(
  BankingNotifier.new,
);
