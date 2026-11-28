import 'package:flutter/material.dart';

class AppTheme {
  // ==============================
  // VASTRADAAN COLOR PALETTE
  // ==============================

  // Main Plum / Berry color
  static const Color primaryColor = Color(0xFF713B5C);

  // Golden Yellow
  static const Color secondaryColor = Color(0xFFE7B84B);

  // Warm Orange
  static const Color orangeColor = Color(0xFFE58A45);

  // Soft Cream Background
  static const Color backgroundColor = Color(0xFFFFF8ED);

  // Soft Pink
  static const Color softPink = Color(0xFFF2E1EB);

  // White
  static const Color cardColor = Colors.white;

  // Main Text
  static const Color textColor = Color(0xFF3B2432);

  // Secondary Text
  static const Color secondaryTextColor = Color(0xFF77716D);

  // Success Green
  static const Color successColor = Color(0xFF6F8F72);

  // ==============================
  // APPLICATION THEME
  // ==============================

  static ThemeData lightTheme = ThemeData(
    useMaterial3: true,

    scaffoldBackgroundColor: backgroundColor,

    colorScheme: ColorScheme.fromSeed(
      seedColor: primaryColor,
      primary: primaryColor,
      secondary: secondaryColor,
      surface: cardColor,
    ),

    appBarTheme: const AppBarTheme(
      backgroundColor: backgroundColor,
      foregroundColor: primaryColor,
      elevation: 0,
      centerTitle: false,
    ),

    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: softPink,

      border: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(14)),
        borderSide: BorderSide.none,
      ),

      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(14)),
        borderSide: BorderSide.none,
      ),

      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(14)),
        borderSide: BorderSide(color: primaryColor, width: 2),
      ),
    ),

    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,

        minimumSize: const Size(double.infinity, 52),

        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),

        elevation: 0,
      ),
    ),

    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: secondaryColor),
    ),
  );
}
