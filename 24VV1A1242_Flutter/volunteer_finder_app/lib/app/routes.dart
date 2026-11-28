import 'package:flutter/material.dart';

import '../screens/auth/forgot_password_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/chat/chat_list_screen.dart';
import '../screens/chat/chat_screen.dart';
import '../screens/notifications/notifications_screen.dart';
import '../screens/profile/change_password_screen.dart';
import '../screens/profile/profile_edit_screen.dart';
import '../screens/requester/request_session_screen.dart';
import '../screens/requester/requester_request_detail_screen.dart';
import '../screens/requester/requester_shell.dart';
import '../screens/requester/volunteer_details_screen.dart';
import '../screens/splash/splash_screen.dart';
import '../screens/volunteer/availability_screen.dart';
import '../screens/volunteer/volunteer_profile_screen.dart';
import '../screens/volunteer/volunteer_request_detail.dart';
import '../screens/volunteer/volunteer_shell.dart';
import '../state/app_state.dart';

class AppRoutes {
  AppRoutes._();

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    final arg = settings.arguments;
    final state = AppState.instance;
    final user = state.currentUser;

    final isPublic = [
      '/',
      '/login',
      '/register',
      '/forgot-password',
    ].contains(settings.name);

    // Only logged-in users may access the app.
    if (!isPublic && user == null) {
      return _route(const LoginScreen(), settings);
    }

    final route = _build(settings.name, arg, user?.role);

    // Role guards: route an authenticated user to their own home if they
    // somehow reach the other role's screens.
    if (route == null) {
      return _route(_roleHome(user?.role), settings);
    }
    return _roleGuard(route, settings, user?.role);
  }

  static Widget? _build(String? name, Object? arg, String? role) {
    switch (name) {
      case '/':
        return const SplashScreen();
      case '/login':
        return const LoginScreen();
      case '/register':
        return const RegisterScreen();
      case '/forgot-password':
        return const ForgotPasswordScreen();
      case '/notifications':
        return const NotificationsScreen();
      case '/volunteer/home':
        return const VolunteerShell();
      case '/user/home':
        return const RequesterShell();
      case '/volunteer/profile':
        return const VolunteerProfileScreen();
      case '/volunteer/availability':
        return const AvailabilityScreen();
      case '/profile-edit':
        return const ProfileEditScreen();
      case '/change-password':
        return const ChangePasswordScreen();
      case '/volunteer/request-detail':
        final map = arg is Map<String, Object?>
            ? arg
            : const <String, Object?>{};
        return VolunteerRequestDetailScreen(
          requestId: (map['requestId'] as String?) ?? '',
        );
      case '/user/volunteer-details':
        return VolunteerDetailsScreen(volunteerId: (arg as String?) ?? '');
      case '/user/request-session':
        return RequestSessionScreen(volunteerId: (arg as String?) ?? '');
      case '/user/request-detail':
        final map = arg is Map<String, Object?>
            ? arg
            : const <String, Object?>{};
        return RequesterRequestDetailScreen(
          requestId: (map['requestId'] as String?) ?? '',
        );
      case '/messages':
        return const ChatListScreen();
      case '/chat':
        return ChatScreen(chatId: arg is String ? arg : '');
      default:
        return null;
    }
  }

  static Widget _roleHome(String? role) {
    return role == 'volunteer'
        ? const VolunteerShell()
        : const RequesterShell();
  }

  static Route<dynamic> _roleGuard(
    Widget screen,
    RouteSettings settings,
    String? role,
  ) {
    if ((settings.name ?? '').startsWith('/volunteer/') &&
        role != 'volunteer') {
      return _route(const RequesterShell(), settings);
    }
    if ((settings.name ?? '').startsWith('/user/') && role != 'requester') {
      return _route(const VolunteerShell(), settings);
    }
    return _route(screen, settings);
  }

  static Route<dynamic> _route(Widget screen, RouteSettings settings) {
    return MaterialPageRoute(settings: settings, builder: (_) => screen);
  }
}
