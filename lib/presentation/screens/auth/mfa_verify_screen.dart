import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/theme/banorte_theme.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/banorte_brand_header.dart';
import '../../providers/auth_provider.dart';

class MfaVerifyScreen extends ConsumerStatefulWidget {
  const MfaVerifyScreen({super.key});

  @override
  ConsumerState<MfaVerifyScreen> createState() => _MfaVerifyScreenState();
}

class _MfaVerifyScreenState extends ConsumerState<MfaVerifyScreen> {
  final _formKey = GlobalKey<FormState>();
  final _codeCtrl = TextEditingController();

  Timer? _cooldownTimer;
  int _cooldownSeconds = 0;
  bool _dialogOpen = false;

  @override
  void initState() {
    super.initState();
    final sentAlready = ref.read(authProvider).mfaChallenge?.otpCorreoEnviado ?? false;
    if (sentAlready) {
      _startCooldown();
    }
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _codeCtrl.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _cooldownTimer?.cancel();
    setState(() => _cooldownSeconds = 60);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_cooldownSeconds <= 1) {
        timer.cancel();
        setState(() => _cooldownSeconds = 0);
      } else {
        setState(() => _cooldownSeconds--);
      }
    });
  }

  Future<void> _submitCode({bool forzarCierre = false}) async {
    if (!_formKey.currentState!.validate()) return;
    await ref.read(authProvider.notifier).verificarTotp(
          codigo: _codeCtrl.text,
          forzarCierreSesionAnterior: forzarCierre,
        );
  }

  Future<void> _sendEmailOtp() async {
    final sent = await ref.read(authProvider.notifier).enviarOtpCorreo();
    if (sent && mounted) {
      _startCooldown();
    }
  }

  Future<void> _showConflictDialog(SessionConflictInfo conflict) async {
    if (_dialogOpen || !mounted) return;
    _dialogOpen = true;
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Sesión activa en otro dispositivo'),
        content: Text(
          '${conflict.message}\n\n'
          'Dispositivo: ${conflict.dispositivo ?? 'Desconocido'}\n'
          'IP: ${conflict.ipOrigen ?? 'Desconocida'}',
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
      await _submitCode(forzarCierre: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<SessionConflictInfo?>(
      authProvider.select((s) => s.sessionConflict),
      (_, next) {
        if (next != null && next.fromMfaVerify) {
          _showConflictDialog(next);
        }
      },
    );

    final authState = ref.watch(authProvider);
    final challenge = authState.mfaChallenge;
    if (challenge == null) {
      return const Scaffold(body: AppLoadingView());
    }

    final isEnrollment = challenge.totpConfiguracionRequerida;
    final isEmailRecovery = challenge.isEmailRecovery;

    return Scaffold(
      appBar: AppBar(
        title: const BanorteBrandLogo(),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: authState.isBusy
              ? null
              : () => ref.read(authProvider.notifier).cancelMfaAndReturnToLogin(),
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: BanorteColors.crimsonSoft,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.security,
                              color: BanorteColors.crimson,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isEmailRecovery
                                      ? 'Confirmar recuperación 2FA'
                                      : (isEnrollment
                                          ? 'Configura Google Authenticator'
                                          : 'Verificación de Seguridad (2FA)'),
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  challenge.correoUsuario,
                                  style: const TextStyle(
                                    color: BanorteColors.mutedText,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if (authState.errorMessage != null) ...[
                        AppAlertBanner(message: authState.errorMessage!, isError: true),
                        const SizedBox(height: 14),
                      ],
                      if (authState.infoMessage != null) ...[
                        AppAlertBanner(message: authState.infoMessage!, isError: false),
                        const SizedBox(height: 14),
                      ],
                      if (isEnrollment &&
                          challenge.otpauthUri != null &&
                          challenge.otpauthUri!.isNotEmpty) ...[
                        const Text(
                          '1. Escanea este código QR en Google Authenticator o Authy (o ingresa la clave manual):',
                          style: TextStyle(fontSize: 13.5, color: BanorteColors.slate),
                        ),
                        const SizedBox(height: 14),
                        Center(
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: BanorteColors.cardBorder),
                            ),
                            child: QrImageView(
                              data: challenge.otpauthUri!,
                              size: 185,
                              backgroundColor: Colors.white,
                            ),
                          ),
                        ),
                        if (challenge.totpSecret != null) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                              color: BanorteColors.surfaceBg,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: BanorteColors.cardBorder),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: SelectableText(
                                    challenge.totpSecret!,
                                    style: const TextStyle(
                                      fontFamily: 'monospace',
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Copiar clave secreta',
                                  onPressed: () {
                                    Clipboard.setData(
                                      ClipboardData(text: challenge.totpSecret!),
                                    );
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Clave TOTP copiada')),
                                    );
                                  },
                                  icon: const Icon(Icons.copy, size: 18),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 18),
                      ] else ...[
                        Text(
                          isEmailRecovery
                              ? 'Ingresa el código temporal de 6 dígitos que enviamos a tu correo electrónico para restablecer tu 2FA.'
                              : 'Ingresa el código de 6 dígitos de tu app autenticadora o el OTP temporal enviado a tu correo.',
                          style: const TextStyle(fontSize: 13.5, color: BanorteColors.slate),
                        ),
                        const SizedBox(height: 16),
                      ],
                      TextFormField(
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        controller: _codeCtrl,
                        keyboardType: TextInputType.number,
                        maxLength: 6,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 8,
                        ),
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        decoration: const InputDecoration(
                          labelText: 'Código de 6 dígitos',
                          hintText: '000000',
                          counterText: '',
                        ),
                        validator: AppValidators.otp6,
                        onFieldSubmitted: (_) => _submitCode(),
                      ),
                      const SizedBox(height: 18),
                      ElevatedButton(
                        onPressed: authState.isBusy ? null : () => _submitCode(),
                        child: authState.isBusy
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Colors.white,
                                ),
                              )
                            : Text(isEmailRecovery ? 'Confirmar recuperación' : 'Verificar y continuar'),
                      ),
                      if (!isEmailRecovery && challenge.otpCorreoDisponible) ...[
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: (authState.isBusy || _cooldownSeconds > 0)
                              ? null
                              : _sendEmailOtp,
                          icon: const Icon(Icons.email_outlined, size: 18),
                          label: Text(
                            _cooldownSeconds > 0
                                ? 'Reenviar código por correo (${_cooldownSeconds}s)'
                                : (challenge.otpCorreoEnviado
                                    ? 'Reenviar código OTP por correo'
                                    : 'Enviar código OTP a mi correo'),
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      TextButton(
                        onPressed: authState.isBusy
                            ? null
                            : () => ref.read(authProvider.notifier).cancelMfaAndReturnToLogin(),
                        child: const Text('Volver al inicio de sesión'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
