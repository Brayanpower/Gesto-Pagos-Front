import 'package:flutter/material.dart';

import '../theme/banorte_theme.dart';

class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    this.color,
    this.backgroundColor,
    this.icon,
    this.compact = false,
  });

  factory StatusBadge.fromStatus(String status, {bool compact = false}) {
    final normalized = status.trim().toUpperCase();
    return switch (normalized) {
      'ACTIVA' || 'EXITOSA' || 'APROBADA' => StatusBadge(
          label: normalized,
          color: BanorteColors.success,
          backgroundColor: BanorteColors.successSoft,
          icon: Icons.check_circle_outline,
          compact: compact,
        ),
      'PENDIENTE_REVISION' || 'PENDIENTE_CONCILIACION' || 'EN_PROCESO' => StatusBadge(
          label: normalized,
          color: BanorteColors.warning,
          backgroundColor: BanorteColors.warningSoft,
          icon: Icons.schedule,
          compact: compact,
        ),
      'RECHAZADA' || 'REVERSADA' || 'CANCELADA' || 'INACTIVA' => StatusBadge(
          label: normalized,
          color: BanorteColors.danger,
          backgroundColor: BanorteColors.dangerSoft,
          icon: Icons.cancel_outlined,
          compact: compact,
        ),
      _ => StatusBadge(
          label: normalized,
          color: BanorteColors.info,
          backgroundColor: BanorteColors.infoSoft,
          icon: Icons.info_outline,
          compact: compact,
        ),
    };
  }

  final String label;
  final Color? color;
  final Color? backgroundColor;
  final IconData? icon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final fg = color ?? BanorteColors.slate;
    final bg = backgroundColor ?? BanorteColors.surfaceBg;
    return Container(
      padding: compact
          ? const EdgeInsets.symmetric(horizontal: 8, vertical: 3)
          : const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: fg.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: compact ? 12 : 14, color: fg),
            SizedBox(width: compact ? 4 : 5),
          ],
          Text(
            label,
            style: TextStyle(
              color: fg,
              fontSize: compact ? 10.5 : 11.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}
