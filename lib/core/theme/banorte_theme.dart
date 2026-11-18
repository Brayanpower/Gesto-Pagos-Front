import 'package:flutter/material.dart';

class BanorteColors {
  BanorteColors._();

  static const Color crimson = Color(0xFFEB0029);
  static const Color crimsonDark = Color(0xFFB8001F);
  static const Color crimsonSoft = Color(0xFFFFEAEE);
  static const Color charcoal = Color(0xFF1C1F26);
  static const Color charcoalLight = Color(0xFF2B303B);
  static const Color slate = Color(0xFF4B5563);
  static const Color mutedText = Color(0xFF6B7280);
  static const Color surfaceBg = Color(0xFFF4F6F9);
  static const Color cardBg = Color(0xFFFFFFFF);
  static const Color cardBorder = Color(0xFFE5E9F0);

  // Semántica
  static const Color success = Color(0xFF0E8A4E);
  static const Color successSoft = Color(0xFFE7F6EE);
  static const Color warning = Color(0xFFC77700);
  static const Color warningSoft = Color(0xFFFFF4E0);
  static const Color danger = Color(0xFFD32F2F);
  static const Color dangerSoft = Color(0xFFFDECEC);
  static const Color info = Color(0xFF1565C0);
  static const Color infoSoft = Color(0xFFE8F1FC);
}

class BanorteBreakpoints {
  BanorteBreakpoints._();

  static const double tablet = 720;
  static const double desktop = 1100;

  static bool isMobile(BuildContext context) =>
      MediaQuery.sizeOf(context).width < tablet;

  static bool isTablet(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    return w >= tablet && w < desktop;
  }

  static bool isDesktop(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= desktop;
}

class BanorteTheme {
  BanorteTheme._();

  static ThemeData lightTheme() {
    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: BanorteColors.crimson,
      onPrimary: Colors.white,
      primaryContainer: BanorteColors.crimsonSoft,
      onPrimaryContainer: BanorteColors.crimsonDark,
      secondary: BanorteColors.charcoal,
      onSecondary: Colors.white,
      secondaryContainer: Color(0xFFE5E7EB),
      onSecondaryContainer: BanorteColors.charcoal,
      tertiary: BanorteColors.info,
      onTertiary: Colors.white,
      error: BanorteColors.danger,
      onError: Colors.white,
      surface: BanorteColors.cardBg,
      onSurface: BanorteColors.charcoal,
      surfaceContainerHighest: BanorteColors.surfaceBg,
      onSurfaceVariant: BanorteColors.slate,
      outline: BanorteColors.cardBorder,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: BanorteColors.surfaceBg,
      appBarTheme: const AppBarTheme(
        backgroundColor: BanorteColors.cardBg,
        foregroundColor: BanorteColors.charcoal,
        elevation: 0,
        scrolledUnderElevation: 1,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: BanorteColors.charcoal,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: BanorteColors.cardBg,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: BanorteColors.cardBorder),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        labelStyle: const TextStyle(color: BanorteColors.slate, fontSize: 14),
        hintStyle: const TextStyle(color: BanorteColors.mutedText, fontSize: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: BanorteColors.cardBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: BanorteColors.cardBorder, width: 1.2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: BanorteColors.crimson, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: BanorteColors.danger, width: 1.4),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: BanorteColors.danger, width: 1.8),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: BanorteColors.crimson,
          foregroundColor: Colors.white,
          disabledBackgroundColor: BanorteColors.cardBorder,
          disabledForegroundColor: BanorteColors.mutedText,
          elevation: 0,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.2,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: BanorteColors.charcoal,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          side: const BorderSide(color: BanorteColors.cardBorder, width: 1.3),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: BanorteColors.crimson,
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.white,
        selectedColor: BanorteColors.crimsonSoft,
        secondarySelectedColor: BanorteColors.crimsonSoft,
        checkmarkColor: BanorteColors.crimson,
        color: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? BanorteColors.crimsonSoft
              : Colors.white,
        ),
        side: WidgetStateBorderSide.resolveWith(
          (states) => BorderSide(
            color: states.contains(WidgetState.selected)
                ? BanorteColors.crimson
                : BanorteColors.cardBorder,
          ),
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        labelStyle: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: WidgetStateColor.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? BanorteColors.crimsonDark
                : BanorteColors.charcoal,
          ),
        ),
        secondaryLabelStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: BanorteColors.crimsonDark,
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: BanorteColors.cardBorder,
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
