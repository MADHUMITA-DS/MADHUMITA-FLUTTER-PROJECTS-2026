import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/routes.dart';
import 'app/theme.dart';
import 'providers/auth_provider.dart';
import 'providers/item_provider.dart';
import 'providers/search_provider.dart';
import 'providers/settings_provider.dart';

Future<void> main() async {
  // Flutter initialization
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Supabase
  await Supabase.initialize(
    url: 'https://wgqbazqnzrvgqfwgexwh.supabase.co',
    publishableKey:
        'sb_publishable_oPLKNvtSwmdTaH7AkYSF1Q_odFA2lc7',
  );

  // Start application
  runApp(const LostFoundApp());
}

class LostFoundApp extends StatelessWidget {
  const LostFoundApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Authentication
        ChangeNotifierProvider(
          create: (_) => AuthProvider(),
        ),

        // Lost & Found items
        ChangeNotifierProvider(
          create: (_) => ItemProvider(),
        ),

        // Search
        ChangeNotifierProvider(
          create: (_) => SearchProvider(),
        ),

        // App settings
        ChangeNotifierProvider(
          create: (_) => SettingsProvider(),
        ),
      ],

      child: Consumer<SettingsProvider>(
        builder: (context, settings, _) {
          return MaterialApp(
            title: 'Lost & Found',
            debugShowCheckedModeBanner: false,

            // Themes
            theme: AppTheme.lightTheme(),
            darkTheme: AppTheme.darkTheme(),

            themeMode: settings.darkMode
                ? ThemeMode.dark
                : ThemeMode.light,

            // Navigation
            initialRoute: AppRoutes.splash,
            routes: AppRoutes.routes,
            onGenerateRoute: AppRoutes.generateRoute,
          );
        },
      ),
    );
  }
}