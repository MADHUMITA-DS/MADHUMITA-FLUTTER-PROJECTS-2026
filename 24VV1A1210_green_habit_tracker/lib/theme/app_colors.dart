import 'package:flutter/material.dart';

/// Curated nature-inspired luxury design palette for Green Habit Tracker.
class AppColors {
  // Primary Forest Greens
  static const Color forestDeep = Color(0xFF1B4332);
  static const Color forestEmerald = Color(0xFF2D6A4F);
  static const Color forestMedium = Color(0xFF40916C);
  static const Color sage = Color(0xFF52B788);
  static const Color mintSoft = Color(0xFF74C69D);
  static const Color mintPale = Color(0xFFB7E4C7);
  static const Color mintLight = Color(0xFFD8F3DC);

  // Surface & Background Colors (Light Mode)
  static const Color backgroundLight = Color(0xFFF7FAF7);
  static const Color surfaceLight = Colors.white;
  static const Color surfaceSubtle = Color(0xFFEFF5F0);
  static const Color borderLight = Color(0xFFE2EBE3);

  // Surface & Background Colors (Dark Mode)
  static const Color backgroundDark = Color(0xFF0F1813);
  static const Color surfaceDark = Color(0xFF15221A);
  static const Color surfaceElevatedDark = Color(0xFF1B2B21);
  static const Color borderDark = Color(0xFF23362B);

  // Text Colors
  static const Color textPrimaryLight = Color(0xFF122118);
  static const Color textSecondaryLight = Color(0xFF5A6F62);
  static const Color textMutedLight = Color(0xFF8A9E92);

  static const Color textPrimaryDark = Color(0xFFFFFFFF);
  static const Color textSecondaryDark = Color(0xFFA2B6A9);
  static const Color textMutedDark = Color(0xFF6F8376);

  // Accents & Gamification
  static const Color gold = Color(0xFFFFB703);
  static const Color goldLight = Color(0xFFFFE3A3);
  static const Color bronze = Color(0xFFCD7F32);
  static const Color silver = Color(0xFF9E9E9E);
  static const Color emeraldTier = Color(0xFF00B4D8);
  static const Color flame = Color(0xFFE76F51);
  static const Color water = Color(0xFF0077B6);

  // Compatibility aliases
  static const Color primary = forestEmerald;
  static const Color primaryLight = forestMedium;
  static const Color primaryDark = forestDeep;
  static const Color accent = mintLight;
  static const Color accentDark = sage;
  static const Color surface = backgroundLight;
  static const Color text = textPrimaryLight;
  static const Color textLight = textSecondaryLight;
  static const Color divider = borderLight;
  static const Color darkGreen = forestDeep;
  static const Color mediumGreen = forestMedium;
  static const Color softGreen = mintLight;
  static const Color lightBackground = backgroundLight;
  static const Color mutedText = textSecondaryLight;
}
