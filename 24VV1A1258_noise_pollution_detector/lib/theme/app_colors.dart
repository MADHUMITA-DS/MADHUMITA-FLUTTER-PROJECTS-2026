import 'package:flutter/material.dart';

/// Noise Gaurd Premium Environmental Design System
/// Mandatory Palette:
/// - Primary Coral: #E76F61
/// - Vibration Amethyst: #9671B5
/// - Light Coral: #F3A08F
/// - Peach: #F6B49B
/// - Light Peach: #FCE3D8
/// - Warm Ivory Background: #FFF8F3
/// - Deep Espresso Text: #49332F
/// - White Cards: #FFFFFF
class AppColors {
  // Brand Core Palette
  static const Color primaryCoral = Color(0xFFE76F61);
  static const Color vibrationAmethyst = Color(0xFF9671B5);
  static const Color lightCoral = Color(0xFFF3A08F);
  static const Color peach = Color(0xFFF6B49B);
  static const Color lightPeach = Color(0xFFFCE3D8);
  static const Color warmIvory = Color(0xFFFFF8F3);
  static const Color deepEspresso = Color(0xFF49332F);
  static const Color whiteCard = Color(0xFFFFFFFF);

  // Common aliases for legacy views & backwards compatibility
  static const Color primary = primaryCoral;
  static const Color primaryDark = Color(0xFFC95549);
  static const Color primaryLight = lightCoral;
  static const Color accent = vibrationAmethyst;

  // Backgrounds & Surfaces (Warm Ivory & Pure White default)
  static const Color lightBackground = warmIvory;
  static const Color lightSurface = whiteCard;
  static const Color lightCard = whiteCard;
  static const Color lightBorder = Color(0xFFF0E4DC);

  // Dark Mode Overrides (Subtle dark espresso base)
  static const Color darkBackground = Color(0xFF1E1716);
  static const Color darkSurface = Color(0xFF2A2120);
  static const Color darkCard = Color(0xFF352B29);
  static const Color darkBorder = Color(0xFF4E3E3B);

  // Text Colors
  static const Color textPrimary = deepEspresso;
  static const Color textSecondary = Color(0xFF7D6561);
  static const Color textMuted = Color(0xFFA8938F);
  static const Color textPrimaryDark = Color(0xFFFFF0EC);
  static const Color textSecondaryDark = Color(0xFFD6C3BF);
  static const Color textPrimaryLight = deepEspresso;
  static const Color textSecondaryLight = Color(0xFF7D6561);

  // Sensor 1: Noise Monitoring (Coral Spectrum)
  static const Color noiseMain = Color(0xFFE76F61);
  static const Color noiseLight = Color(0xFFFCE3D8);
  static const Color noiseDark = Color(0xFFC95549);

  // Sensor 2: Vibration Monitoring (Amethyst Spectrum)
  static const Color vibrationMain = Color(0xFF9671B5);
  static const Color vibrationLight = Color(0xFFEEE5F5);
  static const Color vibrationDark = Color(0xFF765391);

  // Sensor 3: Radiation Monitoring (Light Coral & Peach Spectrum)
  static const Color radiationMain = Color(0xFFF3A08F);
  static const Color radiationLight = Color(0xFFFCE3D8);
  static const Color radiationDark = Color(0xFFD97968);

  // Safety & Status Indicators (Used strictly for functional status)
  static const Color statusSafe = Color(0xFF2E7D32); // Forest Green
  static const Color statusModerate = Color(0xFFED6C02); // Warm Amber
  static const Color statusHigh = Color(0xFFD32F2F); // Crimson Red
  static const Color statusCritical = Color(0xFF765391); // Deep Amethyst / Critical

  // State Aliases
  static const Color levelSafe = statusSafe;
  static const Color levelModerate = statusModerate;
  static const Color levelHigh = statusHigh;
  static const Color levelCritical = statusCritical;

  static const Color success = statusSafe;
  static const Color warning = statusModerate;
  static const Color error = statusHigh;
  static const Color info = vibrationAmethyst;

  /// Noise Decibel Color Resolver
  static Color getNoiseColor(double db) {
    if (db < 50.0) return statusSafe;
    if (db < 70.0) return statusModerate;
    if (db < 85.0) return noiseMain;
    return statusHigh;
  }

  /// Noise Decibel Status Resolver
  static Color getNoiseColorByLevel(String level) {
    switch (level.toUpperCase()) {
      case 'SAFE':
      case 'LOW':
      case 'QUIET':
      case 'VERY QUIET':
        return statusSafe;
      case 'MODERATE':
        return statusModerate;
      case 'HIGH':
        return noiseMain;
      case 'VERY HIGH':
      case 'CRITICAL':
      case 'DANGEROUS':
        return statusHigh;
      default:
        return primaryCoral;
    }
  }

  /// Vibration (mm/s) Color Resolver (ISO 10816 standards)
  static Color getVibrationColor(double mmPerSec) {
    if (mmPerSec < 1.8) return statusSafe; // Good
    if (mmPerSec < 4.5) return vibrationMain; // Acceptable
    if (mmPerSec < 7.1) return statusModerate; // Unsatisfactory
    return statusHigh; // Unacceptable / Danger
  }

  /// Radiation (µSv/h) Color Resolver (Normal background: 0.08 - 0.25 µSv/h)
  static Color getRadiationColor(double uSvPerHour) {
    if (uSvPerHour < 0.30) return statusSafe; // Normal background
    if (uSvPerHour < 1.00) return radiationMain; // Elevated
    if (uSvPerHour < 2.50) return statusModerate; // High alert
    return statusHigh; // Critical hazard
  }

  /// Subtle Card Box Shadow
  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: deepEspresso.withValues(alpha: 0.05),
          blurRadius: 14,
          offset: const Offset(0, 4),
        ),
      ];
}
