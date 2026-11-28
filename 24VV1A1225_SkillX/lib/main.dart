import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config/skillx_config.dart';
import 'database/database_helper.dart';
import 'database/database_service.dart';
import 'services/skillx_backend_health.dart';
import 'splash_screen.dart';
import 'theme/skillx_colors.dart';
import 'theme/skillx_typography.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ============================================================
  // SQLITE CONFIGURATION (legacy / offline diagnostics)
  // ============================================================
  //
  // The primary backend is Supabase. A local SQLite database is retained only
  // for the legacy admin diagnostics screens. No account credentials are ever
  // stored inside it.

  if (kIsWeb) {
    // SQLite configuration for Flutter Web / Chrome.
    databaseFactory = databaseFactoryFfiWeb;
  } else if (Platform.isWindows) {
    // SQLite configuration for Windows desktop.
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  // ============================================================
  // DATABASE INITIALIZATION
  // ============================================================

  // Initialize SQLite database on all supported platforms.
  await DatabaseHelper.instance.database;

  // ============================================================
  // BACKEND CONFIGURATION
  // ============================================================
  //
  // The URL/key live in SkillXConfig so they can be supplied with
  // --dart-define without touching this file.

  if (!SkillXConfig.isBackendConfigured) {
    debugPrint(
      'SkillX: Supabase configuration is missing or malformed. '
      'Supabase.initialize() will fail.',
    );
  }

  await Supabase.initialize(
    url: SkillXConfig.supabaseUrl,
    publishableKey: SkillXConfig.supabaseKey,
  );

  // Probe the project once so a stale project reference is reported here
  // rather than as a confusing "login failed" much later on.
  await SkillXBackendHealth.checkAndLog();

  // Seed the offline admin identity used by the legacy admin diagnostics
  // screens. This is not authentication: no password is stored, and login is
  // performed exclusively through Supabase Auth.
  await DatabaseService().ensureAdminAccount();

  // ============================================================
  // START APPLICATION
  // ============================================================

  runApp(const SkillXApp());
}

class SkillXApp extends StatelessWidget {
  const SkillXApp({super.key});

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = ColorScheme.fromSeed(
      seedColor: SkillXColors.blue,
      brightness: Brightness.light,
    ).copyWith(
      primary: SkillXColors.blue,
      onPrimary: Colors.white,
      secondary: SkillXColors.purple,
      onSecondary: Colors.white,
      tertiary: SkillXColors.pink,
      surface: SkillXColors.surface,
      onSurface: SkillXColors.textPrimary,
      onSurfaceVariant: SkillXColors.textSecondary,
      error: SkillXColors.red,
      onError: Colors.white,
    );

    final textTheme = buildSkillXTextTheme();

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SkillX',

      // ==========================================================
      // THEME
      // ==========================================================

      theme: ThemeData(
        useMaterial3: true,

        colorScheme: colorScheme,

        scaffoldBackgroundColor: SkillXColors.background,

        fontFamily: SkillXFonts.body,

        textTheme: textTheme,

        // --------------------------------------------------------
        // APP BAR
        // --------------------------------------------------------

        appBarTheme: AppBarTheme(
          backgroundColor: SkillXColors.background,
          foregroundColor: SkillXColors.textPrimary,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: false,
          surfaceTintColor: Colors.transparent,
          titleTextStyle: const TextStyle(
            color: SkillXColors.textPrimary,
            fontFamily: SkillXFonts.body,
            fontSize: 19,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.2,
          ),
          iconTheme: const IconThemeData(
            color: SkillXColors.textPrimary,
            size: 24,
          ),
        ),

        // --------------------------------------------------------
        // CARDS
        // --------------------------------------------------------

        cardTheme: CardThemeData(
          color: SkillXColors.surface,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(
              color: SkillXColors.border,
              width: 1,
            ),
          ),
        ),

        // --------------------------------------------------------
        // INPUT FIELDS
        // --------------------------------------------------------

        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: SkillXColors.surface,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 17,
            vertical: 16,
          ),
          hintStyle: const TextStyle(
            color: SkillXColors.textTertiary,
            fontFamily: SkillXFonts.body,
            fontSize: 14,
          ),
          labelStyle: const TextStyle(
            color: SkillXColors.textSecondary,
            fontFamily: SkillXFonts.body,
            fontSize: 14,
          ),
          prefixIconColor: SkillXColors.blue,
          suffixIconColor: SkillXColors.textSecondary,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: const BorderSide(
              color: SkillXColors.borderStrong,
              width: 1.2,
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: const BorderSide(
              color: SkillXColors.borderStrong,
              width: 1.2,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: const BorderSide(
              color: SkillXColors.blue,
              width: 1.6,
            ),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: const BorderSide(
              color: SkillXColors.red,
              width: 1.2,
            ),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: const BorderSide(
              color: SkillXColors.red,
              width: 1.6,
            ),
          ),
        ),

        // --------------------------------------------------------
        // ELEVATED BUTTONS
        // --------------------------------------------------------

        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: SkillXColors.blue,
            foregroundColor: Colors.white,
            elevation: 0,
            minimumSize: const Size(120, 52),
            padding: const EdgeInsets.symmetric(
              horizontal: 22,
              vertical: 15,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            textStyle: const TextStyle(
              fontFamily: SkillXFonts.body,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),

        // --------------------------------------------------------
        // OUTLINED BUTTONS
        // --------------------------------------------------------

        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: SkillXColors.blue,
            side: const BorderSide(
              color: SkillXColors.borderStrong,
              width: 1.2,
            ),
            minimumSize: const Size(120, 48),
            padding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 13,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
            textStyle: const TextStyle(
              fontFamily: SkillXFonts.body,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),

        // --------------------------------------------------------
        // TEXT BUTTONS
        // --------------------------------------------------------

        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: SkillXColors.blue,
            textStyle: const TextStyle(
              fontFamily: SkillXFonts.body,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),

        // --------------------------------------------------------
        // FLOATING ACTION BUTTON
        // --------------------------------------------------------

        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: SkillXColors.blue,
          foregroundColor: Colors.white,
          elevation: 2,
        ),

        // --------------------------------------------------------
        // CHIPS
        // --------------------------------------------------------

        chipTheme: ChipThemeData(
          backgroundColor: SkillXColors.surfaceSoft,
          selectedColor: SkillXColors.blue,
          disabledColor: SkillXColors.surfaceSoft,
          side: const BorderSide(
            color: SkillXColors.border,
            width: 1,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          labelStyle: const TextStyle(
            fontFamily: SkillXFonts.body,
            color: SkillXColors.textPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
          secondaryLabelStyle: const TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: 8,
            vertical: 5,
          ),
        ),

        // --------------------------------------------------------
        // DIVIDERS
        // --------------------------------------------------------

        dividerTheme: const DividerThemeData(
          color: SkillXColors.border,
          thickness: 1,
          space: 1,
        ),

        // --------------------------------------------------------
        // ICONS
        // --------------------------------------------------------

        iconTheme: const IconThemeData(
          color: SkillXColors.textPrimary,
          size: 23,
        ),

        // --------------------------------------------------------
        // SNACKBAR
        // --------------------------------------------------------

        snackBarTheme: SnackBarThemeData(
          backgroundColor: SkillXColors.ink,
          contentTextStyle: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          behavior: SnackBarBehavior.floating,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 18,
          ),
        ),

        // --------------------------------------------------------
        // DIALOGS
        // --------------------------------------------------------

        dialogTheme: DialogThemeData(
          backgroundColor: SkillXColors.surface,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          titleTextStyle: const TextStyle(
            color: SkillXColors.textPrimary,
            fontFamily: SkillXFonts.body,
            fontSize: 19,
            fontWeight: FontWeight.w700,
          ),
          contentTextStyle: const TextStyle(
            color: SkillXColors.textSecondary,
            fontFamily: SkillXFonts.body,
            fontSize: 14,
            height: 1.5,
          ),
        ),

        // --------------------------------------------------------
        // BOTTOM SHEETS
        // --------------------------------------------------------

        bottomSheetTheme: const BottomSheetThemeData(
          backgroundColor: SkillXColors.surface,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(26),
            ),
          ),
        ),

        // --------------------------------------------------------
        // PROGRESS INDICATOR
        // --------------------------------------------------------

        progressIndicatorTheme: const ProgressIndicatorThemeData(
          color: SkillXColors.blue,
        ),

        // --------------------------------------------------------
        // CHECKBOX
        // --------------------------------------------------------

        checkboxTheme: CheckboxThemeData(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(5),
          ),
          side: const BorderSide(
            color: SkillXColors.blue,
            width: 1.4,
          ),
          fillColor: WidgetStateProperty.resolveWith<Color?>(
            (states) {
              if (states.contains(WidgetState.selected)) {
                return SkillXColors.blue;
              }
              return Colors.transparent;
            },
          ),
        ),

        // --------------------------------------------------------
        // SWITCH
        // --------------------------------------------------------

        switchTheme: SwitchThemeData(
          thumbColor: WidgetStateProperty.resolveWith<Color?>(
            (states) {
              if (states.contains(WidgetState.selected)) {
                return Colors.white;
              }
              return SkillXColors.textSecondary;
            },
          ),
          trackColor: WidgetStateProperty.resolveWith<Color?>(
            (states) {
              if (states.contains(WidgetState.selected)) {
                return SkillXColors.blue;
              }
              return SkillXColors.surfaceMuted;
            },
          ),
          trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
        ),

        // --------------------------------------------------------
        // LIST TILES
        // --------------------------------------------------------

        listTileTheme: ListTileThemeData(
          iconColor: SkillXColors.blue,
          textColor: SkillXColors.textPrimary,
          tileColor: Colors.transparent,
          titleTextStyle: const TextStyle(
            fontFamily: SkillXFonts.body,
            color: SkillXColors.textPrimary,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
          subtitleTextStyle: const TextStyle(
            fontFamily: SkillXFonts.body,
            color: SkillXColors.textSecondary,
            fontSize: 13,
          ),
        ),

        // --------------------------------------------------------
        // NAVIGATION BAR
        // --------------------------------------------------------

        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: SkillXColors.surface,
          indicatorColor: SkillXColors.blue.withValues(alpha: 0.12),
          labelTextStyle: WidgetStateProperty.resolveWith<TextStyle>(
            (states) => TextStyle(
              fontFamily: SkillXFonts.body,
              fontSize: 11,
              fontWeight: states.contains(WidgetState.selected)
                  ? FontWeight.w700
                  : FontWeight.w600,
              color: states.contains(WidgetState.selected)
                  ? SkillXColors.blue
                  : SkillXColors.textSecondary,
            ),
          ),
          iconTheme: WidgetStateProperty.resolveWith<IconThemeData>(
            (states) => IconThemeData(
              color: states.contains(WidgetState.selected)
                  ? SkillXColors.blue
                  : SkillXColors.textTertiary,
              size: 25,
            ),
          ),
        ),
      ),

      // ==========================================================
      // INITIAL SCREEN
      // ==========================================================

      home: const SplashScreen(),
    );
  }
}