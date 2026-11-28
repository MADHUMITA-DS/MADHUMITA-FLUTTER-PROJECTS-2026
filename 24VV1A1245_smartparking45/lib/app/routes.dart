import 'package:flutter/material.dart';
import '../screens/splash/splash_screen.dart';
import '../screens/onboarding/onboarding_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/parking/parking_list_screen.dart';
import '../screens/parking/parking_detail_screen.dart';
import '../screens/parking/slot_selection_screen.dart';
import '../screens/booking/booking_form_screen.dart';
import '../screens/booking/booking_confirmation_screen.dart';
import '../screens/payment/payment_screen.dart';
import '../screens/history/booking_history_screen.dart';
import '../screens/ai_assistant/ai_assistant_screen.dart';
import '../screens/admin/admin_dashboard_screen.dart';

class AppRoutes {
  static const String splash = '/splash';
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String register = '/register';
  static const String home = '/home';
  static const String search = '/search';
  static const String parkingList = '/parking-list';
  static const String parkingDetail = '/parking-detail';
  static const String slotSelection = '/slot-selection';
  static const String booking = '/booking';
  static const String payment = '/payment';
  static const String confirmation = '/confirmation';
  static const String bookingHistory = '/booking-history';
  static const String aiAssistant = '/ai-assistant';
  static const String admin = '/admin';

  static Route<dynamic> generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case splash:
        return _buildRoute(const SplashScreen(), settings);
      case onboarding:
        return _buildRoute(const OnboardingScreen(), settings);
      case login:
        return _buildRoute(const LoginScreen(), settings);
      case register:
        return _buildRoute(const RegisterScreen(), settings);
      case home:
        return _buildRoute(const HomeScreen(), settings);
      case search:
      case parkingList:
        return _buildRoute(const ParkingListScreen(), settings);
      case parkingDetail:
        return _buildRoute(
          ParkingDetailScreen(locationId: settings.arguments as String),
          settings,
        );
      case slotSelection:
        return _buildRoute(
          SlotSelectionScreen(locationId: settings.arguments as String),
          settings,
        );
      case booking:
        final args = settings.arguments as Map<String, String>;
        return _buildRoute(
          BookingFormScreen(
            locationId: args['locationId']!,
            slotId: args['slotId']!,
          ),
          settings,
        );
      case payment:
        return _buildRoute(const PaymentScreen(), settings);
      case confirmation:
        return _buildRoute(
          BookingConfirmationScreen(bookingId: settings.arguments as String),
          settings,
        );
      case bookingHistory:
        return _buildRoute(const BookingHistoryScreen(), settings);
      case aiAssistant:
        return _buildRoute(const AiAssistantScreen(), settings);
      case admin:
        return _buildRoute(const AdminDashboardScreen(), settings);
      default:
        return _buildRoute(const SplashScreen(), settings);
    }
  }

  static PageRouteBuilder _buildRoute(Widget page, RouteSettings settings) {
    return PageRouteBuilder(
      settings: settings,
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(opacity: animation, child: child);
      },
      transitionDuration: const Duration(milliseconds: 300),
    );
  }
}