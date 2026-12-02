import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/banorte_theme.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/banorte_brand_header.dart';
import '../../../core/widgets/no_paste_password_field.dart';
import '../../providers/auth_provider.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  bool _obscurePassword = true;
  String _canalMfa = 'TOTP';
  bool _dialogOpen = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit({bool forzarCierre = false}) async {
    if (!_formKey.currentState!.validate()) return;
    await ref.read(authProvider.notifier).login(
          correo: _emailCtrl.text,
          password: _passwordCtrl.text,
          codigoTotp: null,
          forzarCierreSesionAnterior: forzarCierre,
          canalMfa: _canalMfa,
        );
  }

  Future<void> _showSessionConflictDialog(SessionConflictInfo conflict) async {
    if (_dialogOpen || !mounted) return;
    _dialogOpen = true;
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.devices, color: BanorteColors.crimson),
            SizedBox(width: 10),
            Expanded(child: Text('Sesión activa detectada')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(conflict.message),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: BanorteColors.surfaceBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: BanorteColors.cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (conflict.dispositivo != null)
                    Text('Dispositivo: ${conflict.dispositivo}',
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                  if (conflict.ipOrigen != null)
                    Text('IP de origen: ${conflict.ipOrigen}',
                        style: const TextStyle(fontSize: 12.5)),
                  if (conflict.fechaInicio != null)
                    Text('Inicio: ${conflict.fechaInicio}',
                        style: const TextStyle(fontSize: 12.5)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Por seguridad bancaria solo puedes mantener una sesión activa simultáneamente.',
              style: TextStyle(fontSize: 12.5, color: BanorteColors.slate),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(minimumSize: const Size(180, 44)),
            child: const Text('Cerrar sesión anterior'),
          ),
        ],
      ),
    );
    _dialogOpen = false;
    if (!mounted) return;

    ref.read(authProvider.notifier).clearMessages();
    if (confirmed == true) {
      await _submit(forzarCierre: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<SessionConflictInfo?>(
      authProvider.select((s) => s.sessionConflict),
      (_, next) {
        if (next != null && !next.fromMfaVerify) {
          _showSessionConflictDialog(next);
        }
      },
    );

    final authState = ref.watch(authProvider);
    final isDesktop = BanorteBreakpoints.isDesktop(context);

    final formCard = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 460),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!isDesktop) ...[
                  const Center(child: BanorteBrandLogo()),
                  const SizedBox(height: 20),
                ],
                const Text(
                  'Bienvenido a tu Banca Digital',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: BanorteColors.charcoal,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Ingresa con tus credenciales únicas para Web y Móvil.',
                  style: TextStyle(color: BanorteColors.slate, fontSize: 13.5),
                ),
                const SizedBox(height: 18),
                if (authState.errorMessage != null) ...[
                  AppAlertBanner(
                    message: authState.errorMessage!,
                    isError: true,
                    onClose: () => ref.read(authProvider.notifier).clearMessages(),
                  ),
                  const SizedBox(height: 16),
                ],
                if (authState.infoMessage != null) ...[
                  AppAlertBanner(
                    message: authState.infoMessage!,
                    isError: false,
                    onClose: () => ref.read(authProvider.notifier).clearMessages(),
                  ),
                  const SizedBox(height: 16),
                ],
                TextFormField(
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  maxLength: 100,
                  autofillHints: const [AutofillHints.email],
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Correo electrónico',
                    hintText: 'ejemplo@correo.com',
                    prefixIcon: Icon(Icons.mail_outline),
                    counterText: '',
                  ),
                  validator: AppValidators.email,
                ),
                const SizedBox(height: 14),
                NoPastePasswordField(
                  onPasteBlocked: () => showNoPasteNotice(context),
                  child: TextFormField(
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    controller: _passwordCtrl,
                    obscureText: _obscurePassword,
                    enableInteractiveSelection: false,
                    contextMenuBuilder: null,
                    inputFormatters: [
                      NoPasteTextInputFormatter(
                        onPasteBlocked: () => showNoPasteNotice(context),
                      ),
                    ],
                    autofillHints: const [AutofillHints.password],
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _submit(),
                    decoration: InputDecoration(
                      labelText: 'Contraseña',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        onPressed: () =>
                            setState(() => _obscurePassword = !_obscurePassword),
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                    ),
                    validator: AppValidators.loginPassword,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Canal para segundo factor (2FA)',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: BanorteColors.slate,
                  ),
                ),
                const SizedBox(height: 8),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(
                      value: 'TOTP',
                      icon: Icon(Icons.qr_code_2, size: 18),
                      label: Text('Autenticador'),
                    ),
                    ButtonSegment(
                      value: 'EMAIL',
                      icon: Icon(Icons.mark_email_read_outlined, size: 18),
                      label: Text('Correo OTP'),
                    ),
                  ],
                  selected: {_canalMfa},
                  onSelectionChanged: (sel) {
                    setState(() {
                      _canalMfa = sel.first;
                    });
                  },
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: authState.isBusy ? null : () => _submit(),
                  child: authState.isBusy
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Iniciar sesión'),
                ),
                const SizedBox(height: 14),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    TextButton(
                      onPressed: authState.isBusy
                          ? null
                          : () => context.go('/recovery-2fa'),
                      child: const Text('Recuperar acceso 2FA'),
                    ),
                    TextButton(
                      onPressed: authState.isBusy
                          ? null
                          : () => context.go('/register'),
                      child: const Text('Abrir cuenta nueva'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (!isDesktop) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: formCard,
            ),
          ),
        ),
      );
    }

    return Scaffold(
      body: Row(
        children: [
          Expanded(
            flex: 5,
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [BanorteColors.crimson, BanorteColors.crimsonDark],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              padding: const EdgeInsets.all(48),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  BanorteBrandLogo(dark: true),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Banca Digital y Pagos GestoPago con seguridad de grado empresarial.',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 32,
                          fontWeight: FontWeight.w900,
                          height: 1.2,
                          letterSpacing: -0.5,
                        ),
                      ),
                      SizedBox(height: 24),
                      _SecurityFeatureBullet(
                        icon: Icons.verified_user_outlined,
                        title: 'Autenticación 2FA respaldada en servidor',
                        subtitle:
                            'Google Authenticator (TOTP), códigos temporales por correo y códigos de respaldo.',
                      ),
                      SizedBox(height: 16),
                      _SecurityFeatureBullet(
                        icon: Icons.phonelink_lock,
                        title: 'Sesión única simultánea',
                        subtitle:
                            'Detecta sesiones activas entre Web y Móvil y revoca tokens previos al instante.',
                      ),
                      SizedBox(height: 16),
                      _SecurityFeatureBullet(
                        icon: Icons.bolt_outlined,
                        title: 'Pagos protegidos con idempotencia',
                        subtitle:
                            'Prevención de cargos duplicados y conciliación automática ante tiempos de espera.',
                      ),
                    ],
                  ),
                  Text(
                    'GestoPago · Banca Digital Web & Móvil',
                    style: TextStyle(color: Colors.white70, fontSize: 12.5),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            flex: 6,
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(32),
                child: formCard,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SecurityFeatureBullet extends StatelessWidget {
  const _SecurityFeatureBullet({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: Colors.white, size: 22),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
