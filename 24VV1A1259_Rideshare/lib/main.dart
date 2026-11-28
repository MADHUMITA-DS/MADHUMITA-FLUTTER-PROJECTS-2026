import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import 'screens/home_tabs.dart';
import 'screens/login_screen.dart';
import 'database/database_helper.dart';
import 'models/user.dart';
import 'services/session_controller.dart';
import 'theme/app_theme.dart';

export 'screens/home_tabs.dart'
    show HomeScreen, FindRidesPage, MyRidesPage, ChatListPage, ProfilePage;
export 'screens/login_screen.dart' show LoginScreen;
export 'screens/ride_details_screen.dart' show RideDetailsScreen;
export 'widgets/ride_card.dart' show RideCard;
export 'services/authentication.dart' show requireAuthentication;
export 'theme/app_colors.dart' show AppColors;

void main() {
  if (kIsWeb) databaseFactory = databaseFactoryFfiWeb;
  runApp(const RideShareApp());
}

class RideShareApp extends StatefulWidget {
  const RideShareApp({super.key});

  @override
  State<RideShareApp> createState() => _RideShareAppState();
}

class _RideShareAppState extends State<RideShareApp> {
  late final Future<LocalUser?> _session;

  @override
  void initState() {
    super.initState();
    _session = _restoreSession();
  }

  Future<LocalUser?> _restoreSession() async {
    final user = await DatabaseHelper.instance.restoreSession();
    if (user != null) {
      SessionController.instance.signIn(email: user.email, userId: user.id);
    }
    return user;
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RideShare',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: FutureBuilder<LocalUser?>(
        future: _session,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const WelcomeScreen();
          }
          return snapshot.data == null
              ? const WelcomeScreen()
              : const HomeScreen();
        },
      ),
    );
  }
}
