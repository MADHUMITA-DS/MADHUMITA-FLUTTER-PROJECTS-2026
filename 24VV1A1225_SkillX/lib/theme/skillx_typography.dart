import 'package:flutter/material.dart';

import 'skillx_colors.dart';

/// ============================================================
/// SKILLX TYPOGRAPHY SYSTEM
///
/// Display: Sora (700–800, expressive)
/// Body/UI: Manrope (400–700, readable)
///
/// Letter spacing is used intentionally:
///   - display headings: slightly tight (-1%)
///   - labels: slightly widened (+1–5%)
///   - brand: controlled tracking
/// ============================================================
abstract final class SkillXFonts {
  static const String display = 'Sora';
  static const String body = 'Manrope';
}

abstract final class SkillXSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double section = 40;
}

abstract final class SkillXRadius {
  static const double sm = 10;
  static const double md = 14;
  static const double lg = 18;
  static const double xl = 24;
  static const double pill = 999;
}

/// Centralized typography styles for the SkillX brand.
abstract final class SkillXTypography {
  // ---------------------------------------------------------
  // Display / Hero
  // ---------------------------------------------------------

  static const TextStyle displayLarge = TextStyle(
    fontFamily: SkillXFonts.display,
    fontSize: 38,
    height: 1.08,
    fontWeight: FontWeight.w800,
    letterSpacing: -1.2,
    color: SkillXColors.textPrimary,
  );

  static const TextStyle displayMedium = TextStyle(
    fontFamily: SkillXFonts.display,
    fontSize: 32,
    height: 1.1,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.8,
    color: SkillXColors.textPrimary,
  );

  static const TextStyle displaySmall = TextStyle(
    fontFamily: SkillXFonts.display,
    fontSize: 26,
    height: 1.15,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
    color: SkillXColors.textPrimary,
  );

  // ---------------------------------------------------------
  // Headlines
  // ---------------------------------------------------------

  static const TextStyle headlineLarge = TextStyle(
    fontFamily: SkillXFonts.display,
    fontSize: 24,
    height: 1.2,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.3,
    color: SkillXColors.textPrimary,
  );

  static const TextStyle headlineMedium = TextStyle(
    fontFamily: SkillXFonts.display,
    fontSize: 21,
    height: 1.25,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.2,
    color: SkillXColors.textPrimary,
  );

  static const TextStyle headlineSmall = TextStyle(
    fontFamily: SkillXFonts.display,
    fontSize: 18,
    height: 1.28,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.1,
    color: SkillXColors.textPrimary,
  );

  // ---------------------------------------------------------
  // Titles
  // ---------------------------------------------------------

  static const TextStyle titleLarge = TextStyle(
    fontFamily: SkillXFonts.body,
    fontSize: 17,
    height: 1.3,
    fontWeight: FontWeight.w700,
    letterSpacing: 0,
    color: SkillXColors.textPrimary,
  );

  static const TextStyle titleMedium = TextStyle(
    fontFamily: SkillXFonts.body,
    fontSize: 15,
    height: 1.3,
    fontWeight: FontWeight.w700,
    letterSpacing: 0,
    color: SkillXColors.textPrimary,
  );

  // ---------------------------------------------------------
  // Body
  // ---------------------------------------------------------

  static const TextStyle bodyLarge = TextStyle(
    fontFamily: SkillXFonts.body,
    fontSize: 16,
    height: 1.5,
    fontWeight: FontWeight.w500,
    color: SkillXColors.textPrimary,
  );

  static const TextStyle bodyMedium = TextStyle(
    fontFamily: SkillXFonts.body,
    fontSize: 14,
    height: 1.5,
    fontWeight: FontWeight.w500,
    color: SkillXColors.textPrimary,
  );

  static const TextStyle bodySmall = TextStyle(
    fontFamily: SkillXFonts.body,
    fontSize: 13,
    height: 1.45,
    fontWeight: FontWeight.w500,
    color: SkillXColors.textPrimary,
  );

  // ---------------------------------------------------------
  // Labels / metadata
  // ---------------------------------------------------------

  static const TextStyle labelLarge = TextStyle(
    fontFamily: SkillXFonts.body,
    fontSize: 14,
    height: 1.2,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.2,
    color: SkillXColors.textPrimary,
  );

  static const TextStyle labelMedium = TextStyle(
    fontFamily: SkillXFonts.body,
    fontSize: 12,
    height: 1.2,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.4,
    color: SkillXColors.textPrimary,
  );

  static const TextStyle labelSmall = TextStyle(
    fontFamily: SkillXFonts.body,
    fontSize: 11,
    height: 1.2,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.6,
    color: SkillXColors.textSecondary,
  );

  // ---------------------------------------------------------
  // Brand / wordmark
  // ---------------------------------------------------------

  static const TextStyle brand = TextStyle(
    fontFamily: SkillXFonts.display,
    fontSize: 30,
    height: 1.0,
    fontWeight: FontWeight.w800,
    letterSpacing: 0.4,
    color: SkillXColors.textPrimary,
  );

  static const TextStyle brandSmall = TextStyle(
    fontFamily: SkillXFonts.display,
    fontSize: 22,
    height: 1.0,
    fontWeight: FontWeight.w800,
    letterSpacing: 0.4,
    color: SkillXColors.textPrimary,
  );
}

/// Builds the [TextTheme] registered into ThemeData.
TextTheme buildSkillXTextTheme() {
  return TextTheme(
    displayLarge: SkillXTypography.displayLarge.copyWith(fontFamily: SkillXFonts.display),
    displayMedium: SkillXTypography.displayMedium.copyWith(fontFamily: SkillXFonts.display),
    displaySmall: SkillXTypography.displaySmall.copyWith(fontFamily: SkillXFonts.display),
    headlineLarge: SkillXTypography.headlineLarge.copyWith(fontFamily: SkillXFonts.display),
    headlineMedium: SkillXTypography.headlineMedium.copyWith(fontFamily: SkillXFonts.display),
    headlineSmall: SkillXTypography.headlineSmall.copyWith(fontFamily: SkillXFonts.display),
    titleLarge: SkillXTypography.titleLarge,
    titleMedium: SkillXTypography.titleMedium,
    titleSmall: SkillXTypography.titleMedium.copyWith(fontSize: 13, fontWeight: FontWeight.w700),
    bodyLarge: SkillXTypography.bodyLarge,
    bodyMedium: SkillXTypography.bodyMedium,
    bodySmall: SkillXTypography.bodySmall,
    labelLarge: SkillXTypography.labelLarge,
    labelMedium: SkillXTypography.labelMedium,
    labelSmall: SkillXTypography.labelSmall,
  ).apply(bodyColor: SkillXColors.textPrimary);
}