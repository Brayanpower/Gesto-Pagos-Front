import 'package:flutter/material.dart';

import '../theme/banorte_theme.dart';
import '../utils/validators.dart';

class PasswordRequirementsView extends StatelessWidget {
  const PasswordRequirementsView({
    super.key,
    required this.password,
  });

  final String password;

  @override
  Widget build(BuildContext context) {
    final check = AppValidators.evaluatePassword(password);
    final items = <(String, bool)>[
      ('8+ caracteres', check.minLength),
      ('Mayúscula', check.hasUpper),
      ('Minúscula', check.hasLower),
      ('Número', check.hasDigit),
      ('Símbolo @\$!%*?&._-', check.hasSpecial),
    ];

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: items.map((entry) {
        final met = entry.$2;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: met ? BanorteColors.successSoft : BanorteColors.surfaceBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: met ? BanorteColors.success : BanorteColors.cardBorder,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                met ? Icons.check_circle : Icons.radio_button_unchecked,
                size: 13,
                color: met ? BanorteColors.success : BanorteColors.mutedText,
              ),
              const SizedBox(width: 4),
              Text(
                entry.$1,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: met ? BanorteColors.success : BanorteColors.slate,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
