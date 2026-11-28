import 'package:flutter/material.dart';
import 'database/database_helper.dart';
import 'repositories/settings_repository.dart';
import 'repositories/user_repository.dart';
import 'screens/splash_screen.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  DatabaseHelper.ensureFfiInitialized();

  // Pre-load dark mode preference from active user session if exists
  bool initialDarkMode = false;
  try {
    final userRepo = UserRepository();
    final activeId = await userRepo.getActiveUserId();
    if (activeId != null) {
      final settings = await SettingsRepository().getSettings(activeId);
      initialDarkMode = settings.darkModeEnabled;
    }
  } catch (e) {
    debugPrint('[Main] Error loading initial settings: $e');
  }

  runApp(GreenHabitApp(initialDarkMode: initialDarkMode));
}

/// Root Application widget for Green Habit Tracker
class GreenHabitApp extends StatefulWidget {
  final bool initialDarkMode;

  const GreenHabitApp({super.key, this.initialDarkMode = false});

  @override
  State<GreenHabitApp> createState() => _GreenHabitAppState();
}

class _GreenHabitAppState extends State<GreenHabitApp> {
  late bool _darkMode;

  @override
  void initState() {
    super.initState();
    _darkMode = widget.initialDarkMode;
  }

  void _updateThemeMode(bool isDark) {
    setState(() => _darkMode = isDark);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Green Habit Tracker',
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: _darkMode ? ThemeMode.dark : ThemeMode.light,
      home: SplashScreen(onThemeChanged: _updateThemeMode),
    );
  }
}
