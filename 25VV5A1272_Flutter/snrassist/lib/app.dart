import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'core/constants/app_constants.dart';
import 'core/navigation/app_navigator.dart';
import 'core/services/caregiver_alert_listener.dart';
import 'core/services/fcm_service.dart';
import 'core/theme/app_theme.dart';
import 'features/caregiver/presentation/alerts_hub_screen.dart';
import 'features/senior/presentation/medicine_tracker.dart';
import 'features/splash/presentation/splash_screen.dart';
import 'models/enums.dart';
import 'models/user.dart';
import 'providers/auth_controller.dart';
import 'providers/dashboard_providers.dart';

class SnrAssistApp extends StatelessWidget {
  const SnrAssistApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(375, 812),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        return MaterialApp(
          title: AppConstants.appTitle,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          navigatorKey: appNavigatorKey,
          builder: (context, child) {
            return MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.3,
              child: CaregiverAlertListener(
                child: _FcmBootstrap(
                  child: _NotificationRouter(child: child!),
                ),
              ),
            );
          },
          home: const SplashScreen(),
        );
      },
    );
  }
}

/// Watches [fcmBootstrapProvider] so the FCM token is fetched, stored and
/// tracked as soon as a user is signed in. Also warms up local notifications.
class _FcmBootstrap extends ConsumerWidget {
  const _FcmBootstrap({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Firebase is only guaranteed to be live after main() initializes it
    // (not in widget tests), so skip the Firebase-backed providers otherwise.
    if (Firebase.apps.isEmpty) return child;
    ref.watch(fcmBootstrapProvider);
    ref.watch(medReminderSyncProvider);
    ref.watch(healthMonitorBootstrapProvider);
    return child;
  }
}

/// Steers navigation when the user taps a notification: caregivers land on
/// the alerts hub for alert payloads, seniors land on their medicine tracker
/// for med-reminder payloads. Waits for a signed-in profile before routing.
class _NotificationRouter extends ConsumerStatefulWidget {
  const _NotificationRouter({required this.child});

  final Widget child;

  @override
  ConsumerState<_NotificationRouter> createState() => _NotificationRouterState();
}

class _NotificationRouterState extends ConsumerState<_NotificationRouter> {
  bool _routing = false;

  @override
  Widget build(BuildContext context) {
    // No Firebase (widget tests, previews) — nothing to route for yet.
    if (Firebase.apps.isEmpty) return widget.child;

    final profile = ref.watch(authControllerProvider).profile;
    final payload = NotificationService.instance.pendingPayload;

    if (profile != null && payload != null && !_routing) {
      _routing = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _routing = false;
        _navigate(profile, payload);
      });
    }

    return widget.child;
  }

  void _navigate(User profile, String payload) {
    final navigator = appNavigatorKey.currentState;
    final target = _targetFor(profile, payload);
    NotificationService.instance.pendingPayload = null;

    if (navigator == null || target == null) return;

    navigator.push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 380),
        pageBuilder: (_, _, _) => target,
        transitionsBuilder: (_, animation, _, child) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.05),
              end: Offset.zero,
            ).animate(
              CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
            ),
            child: child,
          ),
        ),
      ),
    );
  }

  Widget? _targetFor(User profile, String payload) {
    final isAlert = EmergencyAlertType.values.any((e) => e.name == payload);
    if (profile.role == UserRole.caregiver && isAlert) {
      return const AlertsHubScreen();
    }
    if (profile.role == UserRole.senior && payload == 'med_reminder') {
      return const MedicineTracker();
    }
    return null;
  }
}