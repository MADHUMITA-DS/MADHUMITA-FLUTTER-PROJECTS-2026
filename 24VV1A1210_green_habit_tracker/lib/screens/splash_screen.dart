import 'dart:async';
import 'package:flutter/material.dart';
import '../repositories/user_repository.dart';
import '../theme/app_colors.dart';
import 'auth_screen.dart';
import 'home_screen.dart';
import 'onboarding_screen.dart';

/// Commercial branded splash screen with smooth entry transitions
class SplashScreen extends StatefulWidget {
  final Function(bool) onThemeChanged;

  const SplashScreen({super.key, required this.onThemeChanged});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  final UserRepository _userRepo = UserRepository();
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;
  Timer? _destTimer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.0, 0.7, curve: Curves.easeIn)),
    );

    _controller.forward();
    _destTimer = Timer(const Duration(milliseconds: 1600), _checkDestination);
  }

  @override
  void dispose() {
    _destTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _checkDestination() async {
    if (!mounted) return;

    final onboardingDone = await _userRepo.isOnboardingCompleted();
    final loggedIn = await _userRepo.isLoggedIn();

    Widget destination;
    if (!onboardingDone) {
      destination = OnboardingScreen(onThemeChanged: widget.onThemeChanged);
    } else if (!loggedIn) {
      destination = AuthScreen(onThemeChanged: widget.onThemeChanged);
    } else {
      destination = HomeScreen(onThemeChanged: widget.onThemeChanged);
    }

    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (context, anim, secAnim) => destination,
        transitionsBuilder: (context, anim, secAnim, child) => FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 400),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
      body: Center(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: ScaleTransition(
            scale: _scaleAnimation,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // App Logo with subtle halo
                Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.forestEmerald.withValues(alpha: isDark ? 0.35 : 0.25),
                        blurRadius: 30,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(30),
                    child: Image.asset(
                      'assets/icons/app_logo.jpg',
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Container(
                        color: AppColors.forestEmerald,
                        child: const Center(
                          child: Text('🌱', style: TextStyle(fontSize: 54)),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 28),

                // Title
                Text(
                  'Green Habit Tracker',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                    color: isDark ? Colors.white : AppColors.forestDeep,
                  ),
                ),
                const SizedBox(height: 6),

                // Tagline
                Text(
                  'Live Sustainably • Measure Daily Impact',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                    letterSpacing: 0.2,
                  ),
                ),
                const SizedBox(height: 36),

                // Progress Indicator
                SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: AppColors.forestEmerald,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
