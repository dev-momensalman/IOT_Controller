import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// ─── RC Drive Design System ───────────────────────────────────────────────────
/// Centralized design tokens for the entire application.
/// Inspired by automotive cockpit / aerospace telemetry aesthetics.

class AppColors {
  AppColors._();

  // ── Surface Hierarchy ──
  static const Color surfaceDeep = Color(0xFF08090C);
  static const Color surfacePanel = Color(0xFF10131A);
  static const Color surfaceControl = Color(0xFF181C26);
  static const Color surfaceControlPressed = Color(0xFF1E2433);

  // ── Borders ──
  static const Color borderSubtle = Color(0xFF262C3D);
  static const Color borderFaint = Color(0xFF1A1F2E);

  // ── Accent Colors ──
  static const Color accentCyan = Color(0xFF00E5FF);
  static const Color accentCyanDim = Color(0xFF0097A7);
  static const Color gearAmber = Color(0xFFFFB300);
  static const Color gearAmberDim = Color(0xFFFF9100);
  static const Color hazardRed = Color(0xFFFF3B30);
  static const Color successGreen = Color(0xFF4CAF50);

  // ── Text ──
  static const Color textPrimary = Color(0xFFF1F5F9);
  static const Color textSecondary = Color(0xFFB0BEC5);
  static const Color textMuted = Color(0xFF64748B);
  static const Color textDisabled = Color(0xFF37474F);
}

class AppTypography {
  AppTypography._();

  /// Primary UI font — clean geometric sans-serif
  static TextStyle heading({
    double fontSize = 14,
    FontWeight fontWeight = FontWeight.bold,
    Color color = AppColors.textPrimary,
    double letterSpacing = 1.0,
  }) {
    return GoogleFonts.spaceGrotesk(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
    );
  }

  /// Body text
  static TextStyle body({
    double fontSize = 13,
    FontWeight fontWeight = FontWeight.normal,
    Color color = AppColors.textSecondary,
    double height = 1.5,
  }) {
    return GoogleFonts.spaceGrotesk(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
    );
  }

  /// Label text (small UI labels)
  static TextStyle label({
    double fontSize = 10,
    FontWeight fontWeight = FontWeight.w600,
    Color color = AppColors.textMuted,
    double letterSpacing = 1.5,
  }) {
    return GoogleFonts.spaceGrotesk(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
    );
  }

  /// Instrument / telemetry readout — monospace
  static TextStyle mono({
    double fontSize = 12,
    FontWeight fontWeight = FontWeight.bold,
    Color color = AppColors.accentCyan,
    double letterSpacing = 0,
  }) {
    return GoogleFonts.jetBrainsMono(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
    );
  }
}

class AppDimens {
  AppDimens._();

  // ── Standard heights ──
  static const double buttonHeightPrimary = 52.0;
  static const double buttonHeightCompact = 44.0;

  // ── Corner radii ──
  static const double radiusSmall = 10.0;
  static const double radiusMedium = 14.0;
  static const double radiusLarge = 20.0;

  // ── Spacing ──
  static const double spacingXs = 4.0;
  static const double spacingSm = 8.0;
  static const double spacingMd = 12.0;
  static const double spacingLg = 16.0;
  static const double spacingXl = 24.0;
}

/// Build the app-wide ThemeData
ThemeData buildAppTheme() {
  return ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: AppColors.surfaceDeep,
    colorScheme: const ColorScheme.dark(
      primary: AppColors.accentCyan,
      surface: AppColors.surfacePanel,
      onSurface: AppColors.textPrimary,
      error: AppColors.hazardRed,
    ),
    textTheme: GoogleFonts.spaceGroteskTextTheme(
      ThemeData.dark().textTheme,
    ),
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.surfacePanel,
      elevation: 0,
      iconTheme: IconThemeData(color: AppColors.textSecondary),
    ),
  );
}
