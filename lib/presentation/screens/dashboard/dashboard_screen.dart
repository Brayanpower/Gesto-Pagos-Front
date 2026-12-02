import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/banorte_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../domain/entities/account_profile.dart';
import '../../providers/auth_provider.dart';
import '../../providers/banking_provider.dart';
import '../../providers/history_provider.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  bool _hideBalance = false;
  final _adminSearchCtrl = TextEditingController();
  String _adminSearchQuery = '';

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      await ref.read(bankingProvider.notifier).loadDashboard();
      if (ref.read(authProvider).session?.isCliente == true) {
        await ref.read(historyProvider.notifier).loadHistory(page: 0);
      }
    });
  }

  @override
  void dispose() {
    _adminSearchCtrl.dispose();
    super.dispose();
  }

  ClienteProfile? _findClientForAccount(
    BankingState banking,
    CuentaAhorro cuenta,
  ) {
    if (cuenta.clienteId == null) return null;
    for (final c in banking.allClients) {
      if (c.id == cuenta.clienteId) return c;
    }
    return null;
  }

  Future<void> _openAdminAccountDialog(CuentaAhorro cuenta) async {
    final result =
        await showDialog<({String estatus, double? saldo, String? observacion})>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _AdminAccountDialog(cuenta: cuenta),
    );

    if (result == null || !mounted) return;
    await ref.read(bankingProvider.notifier).revisarCuenta(
          numeroCuenta: cuenta.numeroCuenta,
          estatus: result.estatus,
          observacion: result.observacion,
          saldo: result.saldo,
        );
  }

  Future<void> _openAdminEditClientDialog(ClienteProfile client) async {
    final payload = await showDialog<Map<String, dynamic>>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _AdminEditClientDialog(client: client),
    );

    if (payload == null || !mounted) return;
    await ref.read(bankingProvider.notifier).actualizarClienteAdmin(
          clienteId: client.id,
          data: payload,
        );
  }

  Future<void> _confirmTempPassword(int clienteId, String label) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Generar contraseña temporal'),
        content: Text(
          'Se generará una contraseña temporal aleatoria y se enviará automáticamente al correo de $label. Sus sesiones activas se cerrarán por seguridad.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(minimumSize: const Size(160, 44)),
            child: const Text('Generar y enviar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await ref.read(bankingProvider.notifier).generarPasswordTemporalCliente(clienteId);
  }

  Future<void> _confirmReset2FA(int clienteId, String label) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Restablecer 2FA del cliente'),
        content: Text(
          'Se eliminará la configuración TOTP de $label y deberá vincular Google Authenticator de nuevo en su próximo inicio de sesión.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(minimumSize: const Size(150, 44)),
            child: const Text('Restablecer 2FA'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await ref.read(bankingProvider.notifier).resetearTotpCliente(clienteId);
  }

  Future<void> _dictaminarCuenta(CuentaAhorro cuenta, String estatus) async {
    String? observacion;
    if (estatus == 'RECHAZADA') {
      observacion = await _pedirObservacionRechazo(cuenta.numeroCuenta);
      if (observacion == null) return;
    } else {
      observacion = 'Documentación validada en revisión bancaria.';
    }

    await ref.read(bankingProvider.notifier).revisarCuenta(
          numeroCuenta: cuenta.numeroCuenta,
          estatus: estatus,
          observacion: observacion,
        );
  }

  Future<String?> _pedirObservacionRechazo(String numeroCuenta) {
    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _RejectReasonDialog(numeroCuenta: numeroCuenta),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final session = authState.session;
    final banking = ref.watch(bankingProvider);
    final history = ref.watch(historyProvider);

    if (banking.isLoading && banking.cuenta == null && banking.auditPage == null) {
      return const AppLoadingView(message: 'Cargando resumen bancario...');
    }

    if (banking.errorMessage != null &&
        banking.cuenta == null &&
        banking.auditPage == null) {
      return Padding(
        padding: const EdgeInsets.all(20),
        child: AppErrorView(
          message: banking.errorMessage!,
          onRetry: () => ref.read(bankingProvider.notifier).loadDashboard(),
        ),
      );
    }

    final isAdmin = session?.isAdmin == true;

    return RefreshIndicator(
      color: BanorteColors.crimson,
      onRefresh: () async {
        await ref.read(bankingProvider.notifier).loadDashboard();
        if (!isAdmin) {
          await ref.read(historyProvider.notifier).loadHistory(page: 0);
        }
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Hola, ${session?.nombreCompleto ?? 'Usuario'}',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isAdmin
                      ? 'Panel Administrativo · Revisión de Onboarding y Auditoría'
                      : 'Resumen de tu cuenta y pagos',
                  style: const TextStyle(color: BanorteColors.slate, fontSize: 13.5),
                ),
                const SizedBox(height: 18),
                if (authState.recoveryCodesOnce.isNotEmpty) ...[
                  _RecoveryCodesBanner(
                    codes: authState.recoveryCodesOnce,
                    onAcknowledge: () =>
                        ref.read(authProvider.notifier).acknowledgeRecoveryCodes(),
                  ),
                  const SizedBox(height: 18),
                ],
                if (banking.actionMessage != null) ...[
                  AppAlertBanner(
                    message: banking.actionMessage!,
                    isError: false,
                  ),
                  const SizedBox(height: 16),
                ],
                if (banking.errorMessage != null) ...[
                  AppAlertBanner(message: banking.errorMessage!, isError: true),
                  const SizedBox(height: 16),
                ],
                if (isAdmin)
                  _buildAdminContent(banking)
                else
                  _buildClientContent(banking, history),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildClientContent(BankingState banking, HistoryState history) {
    final cuenta = banking.cuenta;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [BanorteColors.crimson, BanorteColors.crimsonDark],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: BanorteColors.crimson.withValues(alpha: 0.25),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'CUENTA DE ${cuenta?.tipoCuenta ?? 'AHORRO'} · ${AppFormatters.maskAccount(cuenta?.numeroCuenta)}',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.9,
                    ),
                  ),
                  if (cuenta != null) StatusBadge.fromStatus(cuenta.estatus),
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                'Saldo disponible',
                style: TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Text(
                    _hideBalance
                        ? '••••••'
                        : AppFormatters.formatMxn(cuenta?.saldo),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 34,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.6,
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: _hideBalance ? 'Mostrar saldo' : 'Ocultar saldo',
                    onPressed: () => setState(() => _hideBalance = !_hideBalance),
                    icon: Icon(
                      _hideBalance
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
              if (cuenta != null && !cuenta.isActiva) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.black26,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    cuenta.estatus == 'PENDIENTE_REVISION'
                        ? 'Tu cuenta está pendiente de aprobación por un administrador para operar compras.'
                        : 'Cuenta con estatus ${cuenta.estatus}. Observación: ${cuenta.observacionRevision ?? 'N/A'}',
                    style: const TextStyle(color: Colors.white, fontSize: 12.5),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),
        LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 680;
            final actions = [
              _QuickActionTile(
                icon: Icons.bolt,
                title: 'Pagar servicios y recargas',
                subtitle: 'Catálogo GestoPago',
                onTap: () => context.go('/catalogo'),
              ),
              _QuickActionTile(
                icon: Icons.receipt_long,
                title: 'Historial de compras',
                subtitle: 'Comprobantes y movimientos',
                onTap: () => context.go('/historial'),
              ),
              _QuickActionTile(
                icon: Icons.person_outline,
                title: 'Mi perfil y seguridad',
                subtitle: 'Datos y contraseña',
                onTap: () => context.go('/perfil'),
              ),
            ];
            if (compact) {
              return Column(
                children: actions
                    .map((w) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: w,
                        ))
                    .toList(),
              );
            }
            return Row(
              children: [
                Expanded(child: actions[0]),
                const SizedBox(width: 12),
                Expanded(child: actions[1]),
                const SizedBox(width: 12),
                Expanded(child: actions[2]),
              ],
            );
          },
        ),
        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Últimas operaciones',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            TextButton(
              onPressed: () => context.go('/historial'),
              child: const Text('Ver todo'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (history.isLoading && history.items.isEmpty)
          const AppLoadingView(message: 'Cargando operaciones...')
        else if (history.items.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: AppEmptyView(
                title: 'Aún no tienes compras registradas',
                subtitle: 'Explora el catálogo GestoPago para realizar tu primera recarga o pago de servicio.',
                action: ElevatedButton(
                  onPressed: () => context.go('/catalogo'),
                  style: ElevatedButton.styleFrom(minimumSize: const Size(200, 46)),
                  child: const Text('Ir al catálogo'),
                ),
              ),
            ),
          )
        else
          Card(
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: history.items.length > 5 ? 5 : history.items.length,
              separatorBuilder: (_, _) => const Divider(),
              itemBuilder: (ctx, i) {
                final item = history.items[i];
                return InkWell(
                  onTap: () => context.go('/historial'),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Row(
                      children: [
                        const CircleAvatar(
                          backgroundColor: BanorteColors.crimsonSoft,
                          child: Icon(Icons.receipt, color: BanorteColors.crimson, size: 20),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                item.nombreProducto,
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${item.nombreServicio} · UPC ${item.upc} · ${AppFormatters.formatDateTime(item.fechaOperacion)}',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: BanorteColors.mutedText,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              AppFormatters.formatMxn(item.monto),
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                            ),
                            const SizedBox(height: 4),
                            StatusBadge.fromStatus(item.estatus, compact: true),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _buildAdminContent(BankingState banking) {
    final pendientes = banking.pendingAccounts;
    final query = _adminSearchQuery.trim().toLowerCase();
    final filteredAccounts = banking.allAccounts.where((acc) {
      if (query.isEmpty) return true;
      final client = _findClientForAccount(banking, acc);
      return acc.numeroCuenta.toLowerCase().contains(query) ||
          (acc.clienteNombre ?? '').toLowerCase().contains(query) ||
          (client?.nombreCompleto.toLowerCase().contains(query) ?? false) ||
          (client?.correo.toLowerCase().contains(query) ?? false);
    }).toList();
    final auditItems = banking.auditPage?.contenido ?? const [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Cuentas pendientes de revisión (Onboarding)',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        if (pendientes.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: AppEmptyView(
                icon: Icons.task_alt,
                title: 'Bandeja al día',
                subtitle: 'No hay cuentas pendientes de revisión administrativa.',
              ),
            ),
          )
        else
          Card(
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: pendientes.length,
              separatorBuilder: (_, _) => const Divider(),
              itemBuilder: (ctx, idx) {
                final c = pendientes[idx];
                return Padding(
                  padding: const EdgeInsets.all(16),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    runSpacing: 12,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Cuenta ${c.numeroCuenta} · ${c.clienteNombre ?? 'Cliente #${c.clienteId}'}',
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Saldo apertura: ${AppFormatters.formatMxn(c.saldo)} · Creada: ${AppFormatters.formatDateTime(c.fechaCreacion)}',
                            style: const TextStyle(color: BanorteColors.slate, fontSize: 13),
                          ),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          OutlinedButton(
                            onPressed: banking.isActionLoading
                                ? null
                                : () => _dictaminarCuenta(c, 'RECHAZADA'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: BanorteColors.danger,
                              side: const BorderSide(color: BanorteColors.danger),
                            ),
                            child: const Text('Rechazar'),
                          ),
                          const SizedBox(width: 10),
                          ElevatedButton(
                            onPressed: banking.isActionLoading
                                ? null
                                : () => _dictaminarCuenta(c, 'ACTIVA'),
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size(130, 44),
                              backgroundColor: BanorteColors.success,
                            ),
                            child: const Text('Aprobar'),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        const SizedBox(height: 24),
        const Text(
          'Gestión de clientes y cuentas',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _adminSearchCtrl,
          decoration: InputDecoration(
            hintText: 'Buscar por número de cuenta, nombre o correo...',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _adminSearchQuery.isEmpty
                ? null
                : IconButton(
                    onPressed: () {
                      _adminSearchCtrl.clear();
                      setState(() => _adminSearchQuery = '');
                    },
                    icon: const Icon(Icons.close),
                  ),
          ),
          onChanged: (v) => setState(() => _adminSearchQuery = v),
        ),
        const SizedBox(height: 12),
        if (filteredAccounts.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: AppEmptyView(
                icon: Icons.manage_accounts_outlined,
                title: 'Sin cuentas coincidentes',
                subtitle: 'No se encontraron cuentas de clientes para mostrar.',
              ),
            ),
          )
        else
          Card(
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: filteredAccounts.length,
              separatorBuilder: (_, _) => const Divider(),
              itemBuilder: (ctx, idx) {
                final c = filteredAccounts[idx];
                final client = _findClientForAccount(banking, c);
                final displayName =
                    client?.nombreCompleto ?? c.clienteNombre ?? 'Cliente #${c.clienteId ?? '-'}';
                return Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Cuenta ${c.numeroCuenta} · $displayName',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  client != null
                                      ? '${client.correo} · Tel. ${client.telefonoMovil}'
                                      : 'Tipo: ${c.tipoCuenta}',
                                  style: const TextStyle(
                                    color: BanorteColors.slate,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                AppFormatters.formatMxn(c.saldo),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 4),
                              StatusBadge.fromStatus(c.estatus, compact: true),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            onPressed: banking.isActionLoading
                                ? null
                                : () => _openAdminAccountDialog(c),
                            icon: const Icon(Icons.tune, size: 17),
                            label: const Text('Estatus / Saldo'),
                          ),
                          if (client != null)
                            OutlinedButton.icon(
                              onPressed: banking.isActionLoading
                                  ? null
                                  : () => _openAdminEditClientDialog(client),
                              icon: const Icon(Icons.edit_outlined, size: 17),
                              label: const Text('Editar datos'),
                            ),
                          if (c.clienteId != null)
                            OutlinedButton.icon(
                              onPressed: banking.isActionLoading
                                  ? null
                                  : () => _confirmTempPassword(c.clienteId!, displayName),
                              icon: const Icon(Icons.mark_email_unread_outlined, size: 17),
                              label: const Text('Contraseña temporal'),
                            ),
                          if (c.clienteId != null)
                            OutlinedButton.icon(
                              onPressed: banking.isActionLoading
                                  ? null
                                  : () => _confirmReset2FA(c.clienteId!, displayName),
                              icon: const Icon(Icons.qr_code_2, size: 17),
                              label: const Text('Resetear 2FA'),
                            ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        const SizedBox(height: 24),
        const Text(
          'Auditoría reciente de accesos y seguridad',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        Card(
          child: auditItems.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(24),
                  child: AppEmptyView(
                    title: 'Sin eventos recientes',
                    subtitle: 'No hay registros de auditoría disponibles.',
                  ),
                )
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: auditItems.length,
                  separatorBuilder: (_, _) => const Divider(),
                  itemBuilder: (ctx, idx) {
                    final a = auditItems[idx];
                    return ListTile(
                      leading: Icon(
                        a.exitoso ? Icons.verified_outlined : Icons.gpp_bad_outlined,
                        color: a.exitoso ? BanorteColors.success : BanorteColors.danger,
                      ),
                      title: Text(
                        '${a.evento} · ${a.correo}',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                      ),
                      subtitle: Text(
                        '${a.detalle ?? ''} · IP ${a.ipOrigen ?? 'N/A'} · ${AppFormatters.formatDateTime(a.fechaCreacion)}',
                        style: const TextStyle(fontSize: 12, color: BanorteColors.mutedText),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: BanorteColors.crimsonSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: BanorteColors.crimson),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(color: BanorteColors.mutedText, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: BanorteColors.mutedText),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecoveryCodesBanner extends StatelessWidget {
  const _RecoveryCodesBanner({
    required this.codes,
    required this.onAcknowledge,
  });

  final List<String> codes;
  final VoidCallback onAcknowledge;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: BanorteColors.warningSoft,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.vpn_key, color: BanorteColors.warning),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Guarda tus 8 códigos de respaldo 2FA (se muestran una sola vez)',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: codes
                  .map(
                    (c) => Chip(
                      label: SelectableText(
                        c,
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: codes.join('\n')));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Códigos de respaldo copiados')),
                    );
                  },
                  icon: const Icon(Icons.copy, size: 18),
                  label: const Text('Copiar todos'),
                ),
                ElevatedButton(
                  onPressed: onAcknowledge,
                  style: ElevatedButton.styleFrom(minimumSize: const Size(160, 44)),
                  child: const Text('Ya los guardé'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RejectReasonDialog extends StatefulWidget {
  const _RejectReasonDialog({required this.numeroCuenta});

  final String numeroCuenta;

  @override
  State<_RejectReasonDialog> createState() => _RejectReasonDialogState();
}

class _RejectReasonDialogState extends State<_RejectReasonDialog> {
  final _formKey = GlobalKey<FormState>();
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Rechazar cuenta ${widget.numeroCuenta}'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          autovalidateMode: AutovalidateMode.onUserInteraction,
          controller: _ctrl,
          maxLines: 3,
          maxLength: 255,
          decoration: const InputDecoration(
            labelText: 'Motivo u observación obligatoria',
            hintText: 'Ej. CURP o domicilio inconsistente',
            counterText: '',
          ),
          validator: (v) {
            final trimmed = v?.trim() ?? '';
            if (trimmed.length < 5) {
              return 'Indica el motivo del rechazo (mínimo 5 caracteres).';
            }
            if (trimmed.length > 255) {
              return 'La observación no debe exceder 255 caracteres.';
            }
            return null;
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.of(context).pop(_ctrl.text.trim());
            }
          },
          style: ElevatedButton.styleFrom(minimumSize: const Size(140, 44)),
          child: const Text('Rechazar'),
        ),
      ],
    );
  }
}

class _AdminAccountDialog extends StatefulWidget {
  const _AdminAccountDialog({required this.cuenta});

  final CuentaAhorro cuenta;

  @override
  State<_AdminAccountDialog> createState() => _AdminAccountDialogState();
}

class _AdminAccountDialogState extends State<_AdminAccountDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _saldoCtrl;
  late final TextEditingController _obsCtrl;
  late final List<String> _statusOptions;
  late String _selectedStatus;

  @override
  void initState() {
    super.initState();
    _saldoCtrl =
        TextEditingController(text: widget.cuenta.saldo.toStringAsFixed(2));
    _obsCtrl =
        TextEditingController(text: widget.cuenta.observacionRevision ?? '');
    _statusOptions = <String>[
      'ACTIVA',
      'BLOQUEADA',
      'INACTIVA',
      'CANCELADA',
      if (widget.cuenta.estatus == 'PENDIENTE_REVISION') 'RECHAZADA',
    ];
    _selectedStatus = _statusOptions.contains(widget.cuenta.estatus)
        ? widget.cuenta.estatus
        : 'ACTIVA';
  }

  @override
  void dispose() {
    _saldoCtrl.dispose();
    _obsCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Administrar cuenta ${widget.cuenta.numeroCuenta}'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  initialValue: _selectedStatus,
                  decoration:
                      const InputDecoration(labelText: 'Estatus operativo *'),
                  items: _statusOptions
                      .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) {
                      setState(() => _selectedStatus = v);
                    }
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  controller: _saldoCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[\d.]')),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Saldo de la cuenta (MXN) *',
                    prefixText: '\$ ',
                  ),
                  validator: (v) => AppValidators.amount(
                    v,
                    min: 0,
                    max: 9999999999999.99,
                    allowZero: true,
                    maxIntegerDigits: 13,
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  controller: _obsCtrl,
                  maxLines: 2,
                  maxLength: 255,
                  decoration: const InputDecoration(
                    labelText: 'Observación administrativa',
                    hintText: 'Ej. Activación / ajuste de saldo autorizado',
                    counterText: '',
                  ),
                  validator: (v) {
                    final trimmed = v?.trim() ?? '';
                    if (_selectedStatus == 'RECHAZADA' && trimmed.length < 5) {
                      return 'Indica motivo de rechazo (mín. 5 caracteres).';
                    }
                    return AppValidators.optionalMaxLength(
                      v,
                      'La observación',
                      max: 255,
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              final obs = _obsCtrl.text.trim();
              Navigator.of(context).pop((
                estatus: _selectedStatus,
                saldo: double.tryParse(_saldoCtrl.text.trim()),
                observacion: obs.isEmpty ? null : obs,
              ));
            }
          },
          style: ElevatedButton.styleFrom(minimumSize: const Size(140, 44)),
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}

class _AdminEditClientDialog extends StatefulWidget {
  const _AdminEditClientDialog({required this.client});

  final ClienteProfile client;

  @override
  State<_AdminEditClientDialog> createState() => _AdminEditClientDialogState();
}

class _AdminEditClientDialogState extends State<_AdminEditClientDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nombreCtrl;
  late final TextEditingController _segundoCtrl;
  late final TextEditingController _patCtrl;
  late final TextEditingController _matCtrl;
  late final TextEditingController _correoCtrl;
  late final TextEditingController _telCtrl;
  late final TextEditingController _ocupCtrl;
  late final TextEditingController _empCtrl;
  late final TextEditingController _ingCtrl;

  @override
  void initState() {
    super.initState();
    final c = widget.client;
    _nombreCtrl = TextEditingController(text: c.nombre);
    _segundoCtrl = TextEditingController(text: c.segundoNombre ?? '');
    _patCtrl = TextEditingController(text: c.apellidoPaterno);
    _matCtrl = TextEditingController(text: c.apellidoMaterno);
    _correoCtrl = TextEditingController(text: c.correo);
    _telCtrl = TextEditingController(text: c.telefonoMovil);
    _ocupCtrl = TextEditingController(text: c.ocupacion ?? '');
    _empCtrl = TextEditingController(text: c.empresa ?? '');
    _ingCtrl = TextEditingController(
      text: c.ingresoMensual != null ? c.ingresoMensual!.toStringAsFixed(2) : '',
    );
  }

  @override
  void dispose() {
    for (final c in [
      _nombreCtrl,
      _segundoCtrl,
      _patCtrl,
      _matCtrl,
      _correoCtrl,
      _telCtrl,
      _ocupCtrl,
      _empCtrl,
      _ingCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Editar datos · ${widget.client.nombreCompleto}'),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  controller: _nombreCtrl,
                  maxLength: 50,
                  decoration: const InputDecoration(
                    labelText: 'Primer nombre *',
                    counterText: '',
                  ),
                  validator: (v) =>
                      AppValidators.personName(v, 'El primer nombre'),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  controller: _segundoCtrl,
                  maxLength: 50,
                  decoration: const InputDecoration(
                    labelText: 'Segundo nombre (opcional)',
                    counterText: '',
                  ),
                  validator: (v) => AppValidators.personName(
                      v, 'El segundo nombre', optional: true),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  controller: _patCtrl,
                  maxLength: 50,
                  decoration: const InputDecoration(
                    labelText: 'Apellido paterno *',
                    counterText: '',
                  ),
                  validator: (v) =>
                      AppValidators.personName(v, 'El apellido paterno'),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  controller: _matCtrl,
                  maxLength: 50,
                  decoration: const InputDecoration(
                    labelText: 'Apellido materno *',
                    counterText: '',
                  ),
                  validator: (v) =>
                      AppValidators.personName(v, 'El apellido materno'),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  controller: _correoCtrl,
                  keyboardType: TextInputType.emailAddress,
                  maxLength: 100,
                  decoration: const InputDecoration(
                    labelText: 'Correo electrónico *',
                    counterText: '',
                  ),
                  validator: AppValidators.email,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  controller: _telCtrl,
                  keyboardType: TextInputType.phone,
                  maxLength: 10,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Teléfono móvil (10 dígitos) *',
                    counterText: '',
                  ),
                  validator: AppValidators.phone10,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  controller: _ocupCtrl,
                  maxLength: 100,
                  decoration: const InputDecoration(
                    labelText: 'Ocupación *',
                    counterText: '',
                  ),
                  validator: (v) =>
                      AppValidators.requiredText(v, 'La ocupación', max: 100),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  controller: _empCtrl,
                  maxLength: 250,
                  decoration: const InputDecoration(
                    labelText: 'Empresa *',
                    counterText: '',
                  ),
                  validator: (v) =>
                      AppValidators.requiredText(v, 'La empresa', max: 250),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  controller: _ingCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[\d.]')),
                  ],
                  decoration:
                      const InputDecoration(labelText: 'Ingreso mensual (MXN) *'),
                  validator: (v) => AppValidators.amount(
                    v,
                    min: 0.01,
                    max: 9999999999999.99,
                    maxIntegerDigits: 13,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            Navigator.of(context).pop(<String, dynamic>{
              'nombre': _nombreCtrl.text.trim(),
              'segundoNombre': _segundoCtrl.text.trim(),
              'apellidoPaterno': _patCtrl.text.trim(),
              'apellidoMaterno': _matCtrl.text.trim(),
              'correo': _correoCtrl.text.trim().toLowerCase(),
              'telefonoMovil': _telCtrl.text.trim(),
              'ocupacion': _ocupCtrl.text.trim(),
              'empresa': _empCtrl.text.trim(),
              'ingresoMensual': double.parse(_ingCtrl.text.trim()),
            });
          },
          style: ElevatedButton.styleFrom(minimumSize: const Size(140, 44)),
          child: const Text('Guardar cambios'),
        ),
      ],
    );
  }
}
