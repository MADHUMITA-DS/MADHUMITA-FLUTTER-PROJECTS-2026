import 'package:flutter/material.dart';

import '../widgets/common/animations.dart';

/// Colours and the Material 3 theme of the app with a beautiful rainbow palette.
class AppTheme {
  AppTheme._();

  // Color Palette
  static const Color red = Color(0xFFEF5350);
  static const Color orange = Color(0xFFFF9800);
  static const Color yellow = Color(0xFFFBC02D);
  static const Color green = Color(0xFF2E7D32);
  static const Color blue = Color(0xFF2196F3);
  static const Color indigo = Color(0xFF5C6BC0);
  static const Color violet = Color(0xFF9C27B0);
  static const Color teal = Color(0xFF00897B);

  // Background and surface colors
  static const Color backgroundLight = Color(0xFFF5F7FA);
  static const Color cardWhite = Colors.white;
  static const Color primaryText = Color(0xFF263238);
  static const Color secondaryText = Color(0xFF78909C);

  // Primary color set to green
  static const Color primaryGreen = green;
  static const Color lightGreen = Color(0xFF4CAF50);
  static const Color darkGreen = Color(0xFF1B5E20);
  static const Color accentGreen = Color(0xFF81C784);
  static const Color softGreen = Color(0xFFE8F5E9);

  // Supporting colours
  static const Color infoBlue = blue;
  static const Color warningOrange = orange;
  static const Color dangerRed = red;
  static const Color borderGrey = Color(0xFFDDE6DD);
  static const Color textDark = primaryText;
  static const Color textGrey = secondaryText;

  /// Corner radius used by cards, fields and buttons.
  static const double radius = 16;
  static const double smallRadius = 12;

  static ThemeData get lightTheme {
    final colorScheme =
        ColorScheme.fromSeed(
          seedColor: primaryGreen,
          brightness: Brightness.light,
        ).copyWith(
          primary: primaryGreen,
          secondary: lightGreen,
          tertiary: violet,
          surface: cardWhite,
          surfaceContainerHighest: cardWhite,
          error: dangerRed,
        );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: backgroundLight,
      appBarTheme: const AppBarTheme(
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
      ),
      textTheme: const TextTheme(
        headlineMedium: TextStyle(fontWeight: FontWeight.bold, color: textDark),
        titleLarge: TextStyle(fontWeight: FontWeight.w700, color: textDark),
        titleMedium: TextStyle(fontWeight: FontWeight.w600, color: textDark),
        bodyMedium: TextStyle(color: textDark, height: 1.35),
        bodySmall: TextStyle(color: textGrey, height: 1.3),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryGreen,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(double.infinity, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radius),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryGreen,
          minimumSize: const Size(double.infinity, 52),
          side: const BorderSide(color: primaryGreen),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radius),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primaryGreen,
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cardWhite,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 16,
        ),
        border: _fieldBorder(BorderSide(color: borderGrey)),
        enabledBorder: _fieldBorder(BorderSide(color: borderGrey)),
        focusedBorder: _fieldBorder(
          const BorderSide(color: primaryGreen, width: 1.6),
        ),
        errorBorder: _fieldBorder(const BorderSide(color: dangerRed)),
        focusedErrorBorder: _fieldBorder(
          const BorderSide(color: dangerRed, width: 1.6),
        ),
        labelStyle: const TextStyle(color: textGrey),
        prefixIconColor: primaryGreen,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: cardWhite,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
      dividerTheme: const DividerThemeData(color: borderGrey, thickness: 1),
      chipTheme: ChipThemeData(
        backgroundColor: softGreen,
        selectedColor: primaryGreen,
        labelStyle: const TextStyle(
          color: primaryGreen,
          fontWeight: FontWeight.w600,
        ),
        secondaryLabelStyle: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
        side: const BorderSide(color: borderGrey),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(smallRadius),
        ),
      ),
      dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: cardWhite,
        indicatorColor: softGreen,
        surfaceTintColor: Colors.transparent,
        elevation: 12,
        shadowColor: Colors.black.withValues(alpha: 0.08),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontSize: 12,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: states.contains(WidgetState.selected)
                ? primaryGreen
                : textGrey,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? primaryGreen
                : textGrey,
          ),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: primaryGreen,
        linearTrackColor: borderGrey,
      ),
      listTileTheme: const ListTileThemeData(
        iconColor: primaryGreen,
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
      ),
      // The same soft fade + lift for every screen, on every platform.
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: AppPageTransitions(),
          TargetPlatform.iOS: AppPageTransitions(),
          TargetPlatform.macOS: AppPageTransitions(),
          TargetPlatform.windows: AppPageTransitions(),
          TargetPlatform.linux: AppPageTransitions(),
          TargetPlatform.fuchsia: AppPageTransitions(),
        },
      ),
      splashFactory: InkSparkle.splashFactory,
    );
  }

  // Rainbow gradients for beautiful accents
  static const LinearGradient rainbowHeaderGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      red,
      orange,
      yellow,
      green,
      blue,
      indigo,
      violet,
    ],
  );

  static const LinearGradient welcomeGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF4CAF50),
      Color(0xFF2E7D32),
      Color(0xFF1565C0),
    ],
  );

  static const LinearGradient userDashboardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      lightGreen,
      primaryGreen,
      blue,
    ],
  );

  static const LinearGradient adminGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      green,
      darkGreen,
    ],
  );

  static const LinearGradient pointsGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      orange,
      Color(0xFFF57C00),
    ],
  );

  static const LinearGradient wasteGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      green,
      Color(0xFF388E3C),
    ],
  );

  static const LinearGradient pickupGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      blue,
      Color(0xFF1976D2),
    ],
  );

  static const LinearGradient areaGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      violet,
      Color(0xFF7B1FA2),
    ],
  );

  static OutlineInputBorder _fieldBorder(BorderSide side) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(radius),
      borderSide: side,
    );
  }

  // Reusable decoration helpers
  static BoxDecoration rainbowCardDecoration({double radius = 16}) {
    return BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white,
          Color(0xFFFAFBFC),
        ],
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.04),
          blurRadius: 10,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }

  static BoxDecoration coloredCardDecoration(Color color, {double radius = 16}) {
    return BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      color: Colors.white,
      boxShadow: [
        BoxShadow(
          color: color.withValues(alpha: 0.12),
          blurRadius: 12,
          offset: const Offset(0, 6),
        ),
      ],
      border: Border.all(
        color: color.withValues(alpha: 0.2),
        width: 1,
      ),
    );
  }
}
