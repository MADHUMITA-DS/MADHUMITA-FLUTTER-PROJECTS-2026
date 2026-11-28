import 'package:flutter/material.dart';
import '../utils/constants.dart';

/// A selectable brand theme: a display name plus the seed color that the
/// whole Material 3 color scheme is generated from.
class ThemePreset {
  final String name;
  final Color color;

  const ThemePreset(this.name, this.color);
}

class AppTheme {
  AppTheme._();

  /// Dynamic theme presets the user can pick from the profile screen.
  static const List<ThemePreset> presets = [
    ThemePreset('Indigo', Color(0xFF3F51B5)),
    ThemePreset('Teal', Color(0xFF00897B)),
    ThemePreset('Emerald', Color(0xFF2E7D32)),
    ThemePreset('Ocean', Color(0xFF0277BD)),
    ThemePreset('Purple', Color(0xFF6A1B9A)),
    ThemePreset('Sunset', Color(0xFFEF6C00)),
    ThemePreset('Rose', Color(0xFFD81B60)),
    ThemePreset('Graphite', Color(0xFF455A64)),
  ];

  static ThemeData light({Color seed = AppColors.primary}) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.light,
      error: AppColors.error,
    );

    return _base(
      colorScheme: colorScheme,
      scaffoldBackground: AppColors.background,
      appBarBackground: Colors.white,
      appBarForeground: AppColors.textPrimary,
      inputFill: Colors.white,
      inputBorder: AppColors.divider,
      navBackground: Colors.white,
      navUnselected: AppColors.textSecondary,
    );
  }

  static ThemeData dark({Color seed = AppColors.primary}) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.dark,
      error: AppColors.error,
    );

    return _base(
      colorScheme: colorScheme,
      scaffoldBackground: const Color(0xFF0F1219),
      appBarBackground: const Color(0xFF171B26),
      appBarForeground: colorScheme.onSurface,
      inputFill: const Color(0xFF232838),
      inputBorder: const Color(0xFF3A4155),
      navBackground: const Color(0xFF171B26),
      navUnselected: Colors.white54,
    );
  }

  static ThemeData _base({
    required ColorScheme colorScheme,
    required Color scaffoldBackground,
    required Color appBarBackground,
    required Color appBarForeground,
    required Color inputFill,
    required Color inputBorder,
    required Color navBackground,
    required Color navUnselected,
  }) {
    final onPrimary = colorScheme.onPrimary;

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: scaffoldBackground,
      appBarTheme: AppBarTheme(
        backgroundColor: appBarBackground,
        foregroundColor: appBarForeground,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: appBarForeground,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
      ),
      cardTheme: CardThemeData(
        color: colorScheme.surfaceContainerLow,
        elevation: AppNumbers.cardElevation,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppNumbers.radiusMedium),
        ),
        margin: const EdgeInsets.symmetric(
          horizontal: AppNumbers.paddingMedium,
          vertical: AppNumbers.paddingSmall / 2,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: colorScheme.primary,
          foregroundColor: onPrimary,
          elevation: 0,
          padding: const EdgeInsets.symmetric(
            horizontal: AppNumbers.paddingLarge,
            vertical: AppNumbers.paddingMedium,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppNumbers.radiusMedium),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: colorScheme.primary,
          side: BorderSide(color: colorScheme.primary),
          padding: const EdgeInsets.symmetric(
            horizontal: AppNumbers.paddingLarge,
            vertical: AppNumbers.paddingMedium,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppNumbers.radiusMedium),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: inputFill,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppNumbers.radiusMedium),
          borderSide: BorderSide(color: inputBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppNumbers.radiusMedium),
          borderSide: BorderSide(color: inputBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppNumbers.radiusMedium),
          borderSide: BorderSide(color: colorScheme.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppNumbers.radiusMedium),
          borderSide: const BorderSide(color: AppColors.error),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppNumbers.paddingMedium,
          vertical: AppNumbers.paddingMedium,
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppNumbers.radiusSmall),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: navBackground,
        selectedItemColor: colorScheme.primary,
        unselectedItemColor: navUnselected,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
        selectedLabelStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelStyle: const TextStyle(fontSize: 12),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: colorScheme.inverseSurface,
        contentTextStyle: TextStyle(color: colorScheme.onInverseSurface),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppNumbers.radiusSmall),
        ),
      ),
    );
  }
}
