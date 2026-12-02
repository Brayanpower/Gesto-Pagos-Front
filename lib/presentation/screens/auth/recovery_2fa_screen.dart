import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/banorte_theme.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/no_paste_password_field.dart';
import '../../../core/widgets/banorte_brand_header.dart';
import '../../providers/auth_provider.dart';

class Recovery2faScreen extends ConsumerStatefulWidget {
  const Recovery2faScreen({super.key});

  @override
  ConsumerState<Recovery2faScreen> createState() => _Recovery2faScreenState();
}

class _Recovery2faScreenState extends ConsumerState<Recovery2faScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();

  bool _useEmailMode = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_useEmailMode) {
      await ref.read(authProvider.notifier).solicitarRecuperacionCorreo(
            correo: _emailCtrl.text,
            password: _passwordCtrl.text,
          );
    } else {
      await ref.read(authProvider.notifier).recuperarConCodigoRespaldo(
            correo: _emailCtrl.text,
            password: _passwordCtrl.text,
            codigoRecuperacion: _codeCtrl.text,
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    return Scaffold(
      appBar: AppBar(
        title: const BanorteBrandLogo(),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/login'),
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Recuperar acceso 2FA',
                        style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Restablece Google Authenticator usando uno de tus códigos de respaldo o un OTP enviado a tu correo.',
                        style: TextStyle(color: BanorteColors.slate, fontSize: 13.5),
                      ),
                      const SizedBox(height: 16),
                      SegmentedButton<bool>(
                        segments: const [
                          ButtonSegment(
                            value: false,
                            icon: Icon(Icons.vpn_key_outlined, size: 18),
                            label: Text('Código respaldo'),
                          ),
                          ButtonSegment(
                            value: true,
                            icon: Icon(Icons.email_outlined, size: 18),
                            label: Text('OTP por correo'),
                          ),
                        ],
                        selected: {_useEmailMode},
                        onSelectionChanged: (sel) {
                          ref.read(authProvider.notifier).clearMessages();
                          setState(() => _useEmailMode = sel.first);
                        },
                      ),
                      const SizedBox(height: 16),
                      if (authState.errorMessage != null) ...[
                        AppAlertBanner(message: authState.errorMessage!, isError: true),
                        const SizedBox(height: 14),
                      ],
                      TextFormField(
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        controller: _emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'Correo electrónico',
                          prefixIcon: Icon(Icons.mail_outline),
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
                          decoration: InputDecoration(
                            labelText: 'Contraseña actual',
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
                      if (!_useEmailMode) ...[
                        const SizedBox(height: 14),
                        TextFormField(
                          autovalidateMode: AutovalidateMode.onUserInteraction,
                          controller: _codeCtrl,
                          textCapitalization: TextCapitalization.characters,
                          decoration: const InputDecoration(
                            labelText: 'Código de respaldo (XXXX-XXXX)',
                            hintText: 'ABCD-2345',
                            prefixIcon: Icon(Icons.key_outlined),
                          ),
                          validator: AppValidators.recoveryCode,
                        ),
                      ],
                      const SizedBox(height: 20),
                      ElevatedButton(
                        onPressed: authState.isBusy ? null : _submit,
                        child: authState.isBusy
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                _useEmailMode
                                    ? 'Enviar código de recuperación'
                                    : 'Validar y reconfigurar 2FA',
                              ),
                      ),
                      const SizedBox(height: 10),
                      TextButton(
                        onPressed: () => context.go('/login'),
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
