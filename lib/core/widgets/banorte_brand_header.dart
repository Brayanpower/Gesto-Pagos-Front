import 'package:flutter/material.dart';

import '../theme/banorte_theme.dart';

class BanorteBrandLogo extends StatelessWidget {
  const BanorteBrandLogo({
    super.key,
    this.dark = false,
    this.subtitle,
  });

  final bool dark;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final titleColor = dark ? Colors.white : BanorteColors.charcoal;
    final subColor = dark ? Colors.white70 : BanorteColors.mutedText;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: BanorteColors.crimson,
            borderRadius: BorderRadius.circular(10),
            boxShadow: [
              BoxShadow(
                color: BanorteColors.crimson.withValues(alpha: 0.28),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: const Center(
            child: Icon(Icons.account_balance, color: Colors.white, size: 22),
          ),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'GESTOPAGO',
              style: TextStyle(
                color: titleColor,
                fontSize: 18,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.4,
              ),
            ),
            Text(
              subtitle ?? 'Banca Digital',
              style: TextStyle(
                color: subColor,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
