import 'dart:async';

import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'login_screen.dart';
import 'auth_service.dart';
import 'home_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;
  Timer? _userCheckTimer;

  @override
  void initState() {
    super.initState();

    // Animation controller
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    // Logo scale animation
    _scaleAnimation = Tween<double>(
      begin: 0.5,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.elasticOut));

    // Fade animation
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeIn));

    _controller.forward();

    _userCheckTimer = Timer(const Duration(seconds: 3), _checkUser);
  }

  @override
  void dispose() {
    _userCheckTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  // ==========================================
  // CHECK USER LOGIN STATUS
  // ==========================================

  void _checkUser() {
    if (!mounted) return;

    final loggedIn = AuthService.isLoggedIn();

    if (loggedIn) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const HomeScreen()),
      );
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,

      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // ==========================
            // LOGO
            // ==========================
            ScaleTransition(
              scale: _scaleAnimation,

              child: Container(
                width: 125,
                height: 125,

                decoration: BoxDecoration(
                  color: AppTheme.primaryColor,
                  shape: BoxShape.circle,

                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.primaryColor.withValues(alpha: 0.25),

                      blurRadius: 25,

                      offset: const Offset(0, 10),
                    ),
                  ],
                ),

                child: const Icon(
                  Icons.volunteer_activism,
                  size: 65,
                  color: AppTheme.secondaryColor,
                ),
              ),
            ),

            const SizedBox(height: 30),

            // ==========================
            // APP NAME
            // ==========================
            FadeTransition(
              opacity: _fadeAnimation,

              child: const Text(
                'VastraDaan',

                style: TextStyle(
                  fontSize: 42,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryColor,
                  letterSpacing: 0.5,
                ),
              ),
            ),

            const SizedBox(height: 10),

            // ==========================
            // TAGLINE
            // ==========================
            FadeTransition(
              opacity: _fadeAnimation,

              child: const Text(
                'Share Clothes. Spread Hope.',

                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.secondaryColor,
                ),
              ),
            ),

            const SizedBox(height: 45),

            // ==========================
            // LOADING INDICATOR
            // ==========================
            FadeTransition(
              opacity: _fadeAnimation,

              child: const SizedBox(
                width: 28,
                height: 28,

                child: CircularProgressIndicator(
                  strokeWidth: 3,

                  valueColor: AlwaysStoppedAnimation<Color>(
                    AppTheme.primaryColor,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 25),

            FadeTransition(
              opacity: _fadeAnimation,

              child: const Text(
                'Together, we can give clothes a second life.',
                textAlign: TextAlign.center,

                style: TextStyle(
                  fontSize: 14,
                  color: AppTheme.secondaryTextColor,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
