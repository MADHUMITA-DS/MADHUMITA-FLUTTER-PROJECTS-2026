import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'screens/welcome/welcome_screen.dart';
import 'services/app_scope.dart';
import 'services/auth_service.dart';
import 'services/local_data_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AuthService.init();

  try {
    await Firebase.initializeApp();
  } catch (e) {
    // Firebase not configured yet; app will continue using local data
    // until Firebase is configured via flutterfire configure.
  }

  // A single instance of the local data is shared by every screen
  // through AppScope.
  final dataService = LocalDataService();

  runApp(RecyclingTrackerApp(dataService: dataService));
}

class RecyclingTrackerApp extends StatelessWidget {
  final LocalDataService dataService;

  const RecyclingTrackerApp({super.key, required this.dataService});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Recycling Tracker',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      // AppScope is placed above the navigator so that every pushed screen
      // can read and update the same in-memory data.
      builder: (context, child) => AppScope(
        service: dataService,
        child: child ?? const SizedBox.shrink(),
      ),
      home: const WelcomeScreen(),
    );
  }
}
