import 'package:flutter/material.dart';

class AppColors {
  static const Color midnight = Color(0xFF100D24);
  static const Color deepPurple = Color(0xFF17123A);
  static const Color secondarySurface = Color(0xFF1C1740);
  static const Color card = Color(0xFF25204B);
  static const Color electricViolet = Color(0xFF7C3AED);
  static const Color violet = Color(0xFF5533CC);
  static const Color royalBlue = Color(0xFF2563EB);
  static const Color pink = Color(0xFFEC4899);
  static const Color accentPink = Color(0xFFF472B6);
  static const Color primaryText = Color(0xFFFFFFFF);
  static const Color secondaryText = Color(0xFFC4BFE0);
  static const Color error = Color(0xFFFF6B6B);
  static const Color errorSurface = Color(0xFF442334);
  static const Color success = Color(0xFF34D399);
  static const Color cardShadow = Color(0x660A071B);

  static const Color primary = electricViolet;
  static const Color mutedText = secondaryText;
}

class AppGradients {
  static const LinearGradient primary = LinearGradient(
    colors: [AppColors.deepPurple, AppColors.violet],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient secondary = LinearGradient(
    colors: [AppColors.electricViolet, AppColors.royalBlue],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient reward = LinearGradient(
    colors: [AppColors.electricViolet, AppColors.pink],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient wallet = LinearGradient(
    colors: [Color(0xFF24205B), AppColors.royalBlue],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient auth = LinearGradient(
    colors: [
      AppColors.midnight,
      AppColors.deepPurple,
      AppColors.secondarySurface,
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

class AppTextStyles {
  static const String fontFamily = 'Roboto';

  static const TextStyle headline = TextStyle(
    fontSize: 32,
    fontWeight: FontWeight.w800,
    color: AppColors.primaryText,
    height: 1.1,
  );

  static const TextStyle title = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w700,
    color: AppColors.primaryText,
  );

  static const TextStyle body = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w500,
    color: AppColors.secondaryText,
    height: 1.5,
  );

  static const TextStyle caption = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: AppColors.secondaryText,
    letterSpacing: 0.2,
  );
}

ThemeData buildAppTheme() {
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: const ColorScheme.dark(
      primary: AppColors.electricViolet,
      onPrimary: AppColors.primaryText,
      secondary: AppColors.accentPink,
      onSecondary: AppColors.midnight,
      tertiary: AppColors.royalBlue,
      onTertiary: AppColors.primaryText,
      surface: AppColors.card,
      onSurface: AppColors.primaryText,
      error: AppColors.error,
      onError: AppColors.midnight,
      outline: Color(0xFF5A527C),
      surfaceContainerHighest: AppColors.secondarySurface,
    ),
    fontFamily: AppTextStyles.fontFamily,
    scaffoldBackgroundColor: AppColors.midnight,
  );

  final inputBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: const BorderSide(color: Color(0xFF49416D)),
  );

  return base.copyWith(
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.midnight,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: AppColors.primaryText,
      surfaceTintColor: Colors.transparent,
    ),
    cardTheme: CardThemeData(
      elevation: 2,
      margin: EdgeInsets.zero,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(20)),
      ),
      color: AppColors.card,
      shadowColor: AppColors.cardShadow,
      surfaceTintColor: Colors.transparent,
    ),
    textTheme: base.textTheme.copyWith(
      headlineSmall: AppTextStyles.headline.copyWith(fontSize: 28),
      titleLarge: AppTextStyles.title,
      bodyMedium: AppTextStyles.body,
      labelSmall: AppTextStyles.caption,
    ),
    iconTheme: const IconThemeData(color: AppColors.secondaryText),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.secondarySurface,
      labelStyle: const TextStyle(color: AppColors.secondaryText),
      hintStyle: const TextStyle(color: AppColors.secondaryText),
      prefixIconColor: AppColors.secondaryText,
      suffixIconColor: AppColors.secondaryText,
      border: inputBorder,
      enabledBorder: inputBorder,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.accentPink, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.error, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.electricViolet,
        foregroundColor: AppColors.primaryText,
        disabledBackgroundColor: AppColors.secondarySurface,
        disabledForegroundColor: AppColors.secondaryText,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.electricViolet,
        foregroundColor: AppColors.primaryText,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primaryText,
        side: const BorderSide(color: AppColors.electricViolet),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.accentPink,
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.secondarySurface,
      indicatorColor: AppColors.electricViolet.withValues(alpha: 0.35),
      elevation: 0,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final color = states.contains(WidgetState.selected)
            ? AppColors.primaryText
            : AppColors.secondaryText;
        return TextStyle(color: color, fontWeight: FontWeight.w600);
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final color = states.contains(WidgetState.selected)
            ? AppColors.accentPink
            : AppColors.secondaryText;
        return IconThemeData(color: color);
      }),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: AppColors.secondarySurface,
      selectedColor: AppColors.electricViolet,
      secondarySelectedColor: AppColors.royalBlue,
      labelStyle: const TextStyle(color: AppColors.primaryText),
      side: BorderSide.none,
      shape: const StadiumBorder(),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: AppColors.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(24)),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.card,
      contentTextStyle: TextStyle(color: AppColors.primaryText),
      actionTextColor: AppColors.accentPink,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.accentPink,
      linearTrackColor: AppColors.secondarySurface,
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: AppColors.electricViolet,
      foregroundColor: AppColors.primaryText,
    ),
    dividerTheme: const DividerThemeData(
      color: Color(0xFF3A335E),
      thickness: 1,
    ),
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: AppColors.accentPink,
      selectionColor: AppColors.electricViolet,
      selectionHandleColor: AppColors.accentPink,
    ),
    listTileTheme: const ListTileThemeData(
      iconColor: AppColors.secondaryText,
      textColor: AppColors.primaryText,
      tileColor: AppColors.card,
      contentPadding: EdgeInsets.symmetric(horizontal: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(16)),
      ),
    ),
  );
}
