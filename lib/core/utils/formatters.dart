import 'package:intl/intl.dart';

class AppFormatters {
  AppFormatters._();

  static final NumberFormat _mxnFormat = NumberFormat.currency(
    locale: 'es_MX',
    symbol: '\$',
    decimalDigits: 2,
  );

  static String formatMxn(double? amount) {
    return _mxnFormat.format(amount ?? 0);
  }

  static String maskAccount(String? numeroCuenta) {
    final v = numeroCuenta?.trim() ?? '';
    if (v.length <= 4) {
      return '••••';
    }
    return '•••• ${v.substring(v.length - 4)}';
  }

  static String formatDateTime(DateTime? dt) {
    if (dt == null) {
      return '—';
    }
    final day = dt.day.toString().padLeft(2, '0');
    final month = dt.month.toString().padLeft(2, '0');
    final year = dt.year.toString();
    final hour = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$day/$month/$year $hour:$min';
  }

  static DateTime? tryParseBackendDateTime(dynamic raw) {
    if (raw == null) {
      return null;
    }
    final text = raw.toString().trim();
    if (text.isEmpty) {
      return null;
    }
    return DateTime.tryParse(text.contains(' ') ? text.replaceFirst(' ', 'T') : text);
  }
}
