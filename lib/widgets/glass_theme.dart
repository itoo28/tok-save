import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

abstract final class GlassColors {
  static const Color bgTop = Color(0xFF121316);
  static const Color bgMid = Color(0xFF17191E);
  static const Color bgBottom = Color(0xFF1E2126);

  static const Color surfaceSolid = Color(0xFF1B1E24);
  static const Color textPrimary = Color(0xFFF3F4F6);
  static const Color textSecondary = Color(0xFFB8BFC9);
  static const Color textMuted = Color(0xFF9098A6);

  static const Color silverHighlight = Color(0xFFE2E6EE);
  static const Color silverMid = Color(0xFFB4BCC8);
  static const Color ambientGlowLight = Color(0xFFA8B0BE);
  static const Color ambientGlowSlate = Color(0xFF646C7A);

  static const Color success = Color(0xFF7DD3A8);
  static const Color error = Color(0xFFF28B82);

  static Color glassFill([double alpha = 0.07]) =>
      Colors.white.withValues(alpha: alpha);

  static Color glassBorder([double alpha = 0.14]) =>
      Colors.white.withValues(alpha: alpha);
}

abstract final class GlassTheme {
  static ThemeData buildTheme() {
    final base = ThemeData(
      brightness: Brightness.dark,
      useMaterial3: true,
      scaffoldBackgroundColor: GlassColors.bgTop,
      colorScheme: const ColorScheme.dark(
        primary: GlassColors.silverHighlight,
        onPrimary: GlassColors.bgTop,
        secondary: GlassColors.silverMid,
        onSecondary: GlassColors.bgTop,
        surface: GlassColors.surfaceSolid,
        onSurface: GlassColors.textPrimary,
        error: GlassColors.error,
        onError: GlassColors.bgTop,
      ),
    );

    final textTheme = GoogleFonts.plusJakartaSansTextTheme(base.textTheme).apply(
      bodyColor: GlassColors.textPrimary,
      displayColor: GlassColors.textPrimary,
    );

    return base.copyWith(
      textTheme: textTheme,
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF23272F),
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: GlassColors.textPrimary,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: GlassColors.glassBorder(0.18)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: const Color(0xFF1C1F25),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: GlassColors.glassBorder(0.16)),
        ),
      ),
    );
  }
}
