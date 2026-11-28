import 'package:flutter/material.dart';

/// ============================================================
/// SKILLX COLOR SYSTEM
///
/// A bright, colorful, premium palette for a modern student
/// skill-exchange community. Used everywhere across the app.
/// ============================================================
abstract final class SkillXColors {
  // ---------------------------------------------------------
  // Primary vibes
  // ---------------------------------------------------------
  static const Color blue = Color(0xFF2563EB);
  static const Color purple = Color(0xFF7C3AED);
  static const Color pink = Color(0xFFEC4899);
  static const Color orange = Color(0xFFF97316);
  static const Color cyan = Color(0xFF06B6D4);
  static const Color green = Color(0xFF22C55E);
  static const Color yellow = Color(0xFFFACC15);
  static const Color red = Color(0xFFEF4444);

  // ---------------------------------------------------------
  // Bases
  // ---------------------------------------------------------
  static const Color background = Color(0xFFF8FAFC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceSoft = Color(0xFFF1F5F9);
  static const Color surfaceMuted = Color(0xFFE2E8F0);

  static const Color textPrimary = Color(0xFF111827);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color textTertiary = Color(0xFF94A3B8);

  static const Color border = Color(0xFFE2E8F0);
  static const Color borderStrong = Color(0xFFCBD5E1);

  // ---------------------------------------------------------
  // Brand
  // ---------------------------------------------------------
  static const Color ink = Color(0xFF0F172A);

  // ---------------------------------------------------------
  // Signature gradients
  // ---------------------------------------------------------
  static const List<Color> gradientBluePurple = [blue, purple];
  static const List<Color> gradientPurplePink = [purple, pink];
  static const List<Color> gradientOrangePink = [orange, pink];
  static const List<Color> gradientCyanBlue = [cyan, blue];
  static const List<Color> gradientGreenCyan = [green, cyan];

  static const List<Color> brandGradient = gradientBluePurple;

  // ---------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------
  static LinearGradient linear(List<Color> colors,
      {AlignmentGeometry begin = Alignment.centerLeft,
      AlignmentGeometry end = Alignment.centerRight}) {
    return LinearGradient(
      colors: colors,
      begin: begin,
      end: end,
    );
  }

  static LinearGradient brandLinear({
    AlignmentGeometry begin = Alignment.topLeft,
    AlignmentGeometry end = Alignment.bottomRight,
  }) {
    return LinearGradient(
      colors: brandGradient,
      begin: begin,
      end: end,
    );
  }

  /// Picks a color from a list deterministically by index.
  static Color accentForIndex(int index) {
    const palette = [
      blue,
      purple,
      pink,
      orange,
      cyan,
      green,
      yellow,
    ];
    return palette[index % palette.length];
  }

  /// Deterministically picks a gradient for a skill/user by index.
  static List<Color> gradientForIndex(int index) {
    const gradients = [
      gradientBluePurple,
      gradientPurplePink,
      gradientOrangePink,
      gradientCyanBlue,
      gradientGreenCyan,
      [pink, orange],
      [purple, blue],
      [cyan, green],
    ];
    return gradients[index % gradients.length];
  }
}