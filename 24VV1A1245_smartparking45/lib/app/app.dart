import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/booking_provider.dart';
import '../providers/notification_provider.dart';
import '../providers/parking_provider.dart';
import '../providers/theme_provider.dart';
import '../services/booking_service.dart';
import '../services/notification_service.dart';
import '../services/parking_service.dart';
import 'theme.dart';
import 'routes.dart';

class SmartParkingApp extends StatelessWidget {
  const SmartParkingApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        Provider<ParkingService>(create: (_) => ParkingService()),
        Provider<NotificationService>(create: (_) => NotificationService()),
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(
          create: (ctx) =>
              ParkingProvider(parkingService: ctx.read<ParkingService>()),
        ),
        ChangeNotifierProvider(
          create: (ctx) => BookingProvider(
            bookingService: BookingService(),
            notificationService: ctx.read<NotificationService>(),
            parkingService: ctx.read<ParkingService>(),
          ),
        ),
        ChangeNotifierProvider(
          create: (ctx) => NotificationProvider(
            notificationService: ctx.read<NotificationService>(),
          ),
        ),
      ],
      child: const _MaterialApp(),
    );
  }
}

class _MaterialApp extends StatelessWidget {
  const _MaterialApp();

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();

    return MaterialApp(
      title: 'Smart Parking',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(seed: themeProvider.seedColor),
      darkTheme: AppTheme.dark(seed: themeProvider.seedColor),
      themeMode: themeProvider.mode,
      initialRoute: AppRoutes.splash,
      onGenerateRoute: AppRoutes.generateRoute,
    );
  }
}
