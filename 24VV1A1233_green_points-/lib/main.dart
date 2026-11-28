import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  runApp(GreenPointsApp(firebaseInitialization: _initializeFirebase()));
}

Future<String?> _initializeFirebase() async {
  String? firebaseConfigurationError;

  try {
    if (kIsWeb) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    } else {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
  } on Object catch (error) {
    firebaseConfigurationError =
        'Firebase initialization failed. Please check your Firebase configuration. $error';
  }
  return firebaseConfigurationError;
}
