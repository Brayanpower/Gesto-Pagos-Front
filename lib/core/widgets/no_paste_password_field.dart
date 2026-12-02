import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Impide pegar contraseñas múltiples caracteres de golpe (Ctrl+V / Cmd+V / menú contextual),
/// obligando al usuario a capturar cada carácter manualmente.
class NoPasteTextInputFormatter extends TextInputFormatter {
  NoPasteTextInputFormatter({this.onPasteBlocked});

  final VoidCallback? onPasteBlocked;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final added = newValue.text.length - oldValue.text.length;
    if (added > 1) {
      onPasteBlocked?.call();
      return oldValue;
    }
    return newValue;
  }
}

/// Envuelve un campo de contraseña bloqueando el comando `PasteTextIntent`
/// y deshabilitando el menú contextual para evitar pegar texto.
class NoPastePasswordField extends StatelessWidget {
  const NoPastePasswordField({
    super.key,
    required this.child,
    this.onPasteBlocked,
  });

  final Widget child;
  final VoidCallback? onPasteBlocked;

  @override
  Widget build(BuildContext context) {
    return Actions(
      actions: <Type, Action<Intent>>{
        PasteTextIntent: CallbackAction<PasteTextIntent>(
          onInvoke: (_) {
            onPasteBlocked?.call();
            return null;
          },
        ),
      },
      child: child,
    );
  }
}

void showNoPasteNotice(BuildContext context) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      const SnackBar(
        content: Text(
          'Por seguridad, no se permite pegar la contraseña. Escríbela manualmente.',
        ),
        duration: Duration(seconds: 2),
      ),
    );
}
