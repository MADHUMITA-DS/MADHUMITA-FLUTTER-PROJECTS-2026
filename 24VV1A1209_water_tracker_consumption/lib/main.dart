import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'database/app_database.dart';
import 'models/user_profile.dart';
import 'repositories/app_state_repository.dart';
import 'repositories/user_repository.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/splash_screen.dart';
import 'services/notification_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppDatabase.instance.database;
  if (!kIsWeb) {
    await NotificationService.init();
  }
  runApp(const WaterTrackerApp());
}

class WaterTrackerApp extends StatelessWidget {
  const WaterTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Water Consumption Tracker',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      home: const AppGate(),
    );
  }
}

class AppGate extends StatefulWidget {
  const AppGate({super.key});

  @override
  State<AppGate> createState() => _AppGateState();
}

class _AppGateState extends State<AppGate> {
  bool _loading = true;
  UserProfile? _user;
  bool _showOnboarding = false;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final user = await UserRepository().getActiveUser();
    final onboarding = await AppStateRepository().getOnboardingCompleted();
    if (!mounted) return;
    setState(() {
      _user = user;
      _showOnboarding = user == null && !onboarding;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const SplashScreen();
    }
    if (_user != null) {
      return HomeScreen(user: _user!);
    }
    if (_showOnboarding) {
      return const OnboardingScreen();
    }
    return const LoginScreen();
  }
}
