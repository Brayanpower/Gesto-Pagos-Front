import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/banorte_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/no_paste_password_field.dart';
import '../../../core/widgets/password_requirements_view.dart';
import '../../../core/widgets/status_badge.dart';
import '../../providers/auth_provider.dart';
import '../../providers/banking_provider.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  Future<void> _openChangePasswordDialog() async {
    final result = await showDialog<({String actual, String nueva})>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _ChangePasswordDialog(),
    );

    if (result == null || !mounted) return;
    await ref
        .read(bankingProvider.notifier)
        .cambiarMiPassword(
          passwordActual: result.actual,
          nuevaPassword: result.nueva,
        );
  }

  Future<void> _confirmLogout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cerrar sesión'),
        content: const Text('¿Deseas cerrar tu sesión actual?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(minimumSize: const Size(120, 44)),
            child: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );
    if (confirm == true && mounted) {
      await ref.read(authProvider.notifier).logout(allDevices: false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final session = authState.session;
    final banking = ref.watch(bankingProvider);
    final profile = banking.profile;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Mi Perfil',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              const Text(
                'Datos de tu cuenta y seguridad.',
                style: TextStyle(color: BanorteColors.slate, fontSize: 13.5),
              ),
              const SizedBox(height: 18),
              if (banking.actionMessage != null) ...[
                AppAlertBanner(
                  message: banking.actionMessage!,
                  isError: false,
                  onClose: () =>
                      ref.read(bankingProvider.notifier).clearMessages(),
                ),
                const SizedBox(height: 14),
              ],
              if (banking.errorMessage != null) ...[
                AppAlertBanner(
                  message: banking.errorMessage!,
                  isError: true,
                  onClose: () =>
                      ref.read(bankingProvider.notifier).clearMessages(),
                ),
                const SizedBox(height: 14),
              ],
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const CircleAvatar(
                            radius: 26,
                            backgroundColor: BanorteColors.crimsonSoft,
                            child: Icon(
                              Icons.person,
                              color: BanorteColors.crimson,
                              size: 28,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  profile?.nombreCompleto ??
                                      session?.nombreCompleto ??
                                      'Usuario',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  profile?.correo ?? session?.correo ?? '',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: BanorteColors.slate,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (session?.isAdmin == true) ...[
                            const SizedBox(width: 8),
                            const StatusBadge(
                              label: 'ADMIN',
                              color: BanorteColors.crimson,
                              backgroundColor: BanorteColors.crimsonSoft,
                            ),
                          ],
                        ],
                      ),
                      if (profile != null) ...[
                        const SizedBox(height: 18),
                        const Divider(),
                        const SizedBox(height: 12),
                        _infoLine('CURP', profile.curp),
                        _infoLine('RFC', profile.rfc),
                        _infoLine('Teléfono móvil', profile.telefonoMovil),
                        if (profile.ocupacion != null)
                          _infoLine(
                            'Ocupación',
                            '${profile.ocupacion} (${profile.empresa ?? ''})',
                          ),
                        if (profile.ingresoMensual != null)
                          _infoLine(
                            'Ingreso mensual',
                            AppFormatters.formatMxn(profile.ingresoMensual),
                          ),
                      ],
                      const SizedBox(height: 20),
                      LayoutBuilder(
                        builder: (ctx, c) {
                          final btnPassword = OutlinedButton.icon(
                            onPressed: banking.isActionLoading
                                ? null
                                : _openChangePasswordDialog,
                            icon: const Icon(Icons.password_outlined, size: 18),
                            label: const Text('Cambiar contraseña'),
                          );
                          final btnLogout = ElevatedButton.icon(
                            onPressed: authState.isBusy ? null : _confirmLogout,
                            icon: const Icon(Icons.logout, size: 18),
                            label: const Text('Cerrar sesión'),
                          );
                          if (c.maxWidth < 520) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                btnPassword,
                                const SizedBox(height: 10),
                                btnLogout,
                              ],
                            );
                          }
                          return Row(
                            children: [
                              Expanded(child: btnPassword),
                              const SizedBox(width: 12),
                              Expanded(child: btnLogout),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoLine(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(color: BanorteColors.slate, fontSize: 13.5),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChangePasswordDialog extends StatefulWidget {
  const _ChangePasswordDialog();

  @override
  State<_ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<_ChangePasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _actualCtrl = TextEditingController();
  final _nuevaCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  bool _obsActual = true;
  bool _obsNueva = true;
  bool _obsConfirm = true;

  @override
  void dispose() {
    _actualCtrl.dispose();
    _nuevaCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Cambiar contraseña'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                NoPastePasswordField(
                  onPasteBlocked: () => showNoPasteNotice(context),
                  child: TextFormField(
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    controller: _actualCtrl,
                    obscureText: _obsActual,
                    enableInteractiveSelection: false,
                    contextMenuBuilder: null,
                    inputFormatters: [
                      NoPasteTextInputFormatter(
                        onPasteBlocked: () => showNoPasteNotice(context),
                      ),
                    ],
                    decoration: InputDecoration(
                      labelText: 'Contraseña actual *',
                      suffixIcon: IconButton(
                        onPressed: () => setState(() => _obsActual = !_obsActual),
                        icon: Icon(
                          _obsActual
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                    ),
                    validator: AppValidators.loginPassword,
                  ),
                ),
                const SizedBox(height: 12),
                NoPastePasswordField(
                  onPasteBlocked: () => showNoPasteNotice(context),
                  child: TextFormField(
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    controller: _nuevaCtrl,
                    obscureText: _obsNueva,
                    enableInteractiveSelection: false,
                    contextMenuBuilder: null,
                    inputFormatters: [
                      NoPasteTextInputFormatter(
                        onPasteBlocked: () => showNoPasteNotice(context),
                      ),
                    ],
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: 'Nueva contraseña *',
                      helperText:
                          'Mín. 8 caracteres: mayúscula, minúscula, número y símbolo.',
                      helperMaxLines: 2,
                      suffixIcon: IconButton(
                        onPressed: () => setState(() => _obsNueva = !_obsNueva),
                        icon: Icon(
                          _obsNueva
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                    ),
                    validator: (v) {
                      final base = AppValidators.strongPassword(v);
                      if (base != null) return base;
                      if (v != null && v == _actualCtrl.text) {
                        return 'La nueva contraseña debe ser diferente a la actual.';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(height: 8),
                PasswordRequirementsView(password: _nuevaCtrl.text),
                const SizedBox(height: 12),
                NoPastePasswordField(
                  onPasteBlocked: () => showNoPasteNotice(context),
                  child: TextFormField(
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    controller: _confirmCtrl,
                    obscureText: _obsConfirm,
                    enableInteractiveSelection: false,
                    contextMenuBuilder: null,
                    inputFormatters: [
                      NoPasteTextInputFormatter(
                        onPasteBlocked: () => showNoPasteNotice(context),
                      ),
                    ],
                    decoration: InputDecoration(
                      labelText: 'Confirmar nueva contraseña *',
                      suffixIcon: IconButton(
                        onPressed: () =>
                            setState(() => _obsConfirm = !_obsConfirm),
                        icon: Icon(
                          _obsConfirm
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                    ),
                    validator: (v) =>
                        AppValidators.confirmPassword(v, _nuevaCtrl.text),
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
            if (_formKey.currentState!.validate()) {
              Navigator.of(context)
                  .pop((actual: _actualCtrl.text, nueva: _nuevaCtrl.text));
            }
          },
          style: ElevatedButton.styleFrom(minimumSize: const Size(150, 44)),
          child: const Text('Actualizar'),
        ),
      ],
    );
  }
}
