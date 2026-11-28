import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

import 'database/database_helper.dart';
import 'screens/splash_screen.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Initialize Smart EcoNexa database
  await DatabaseHelper.instance.database;

  runApp(const SmartEcoNexaApp());
}

class SmartEcoNexaApp extends StatelessWidget {
  const SmartEcoNexaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Smart EcoNexa',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2E7D32)),
        useMaterial3: true,
      ),
      home: const SplashScreen(),
    );
  }
}
