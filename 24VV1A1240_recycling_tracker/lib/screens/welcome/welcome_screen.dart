import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../widgets/buttons/primary_button.dart';
import '../../widgets/common/animations.dart';
import '../../widgets/common/app_logo.dart';
import '../auth/login_screen.dart';
import '../auth/signup_screen.dart';

/// First screen of the app. The user can either create an account
/// (Get Started) or log in with an existing one.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFF1F8E9), AppTheme.backgroundLight],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Center(
              child: ConstrainedBox(
                // Keeps the layout good on both small and large screens.
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 24),
                    // The whole welcome screen fades in piece by piece.
                    FadeSlideIn(
                      offset: const Offset(0, 0.03),
                      scaleFrom: 0.9,
                      child: Container(
                        width: 140,
                        height: 140,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              AppTheme.green,
                              AppTheme.blue,
                              AppTheme.violet,
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.violet.withValues(alpha: 0.25),
                              blurRadius: 20,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child:                         Container(
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white,
                          ),
                          child: const Center(child: AppLogo(size: 90)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),
                    const FadeSlideIn(
                      delay: Duration(milliseconds: 90),
                      child: Text(
                        'Recycling Tracker',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryGreen,
                          letterSpacing: -0.5,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    const FadeSlideIn(
                      delay: Duration(milliseconds: 160),
                      child: Text(
                        'Track, manage and improve recycling in your area.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 15.5,
                          color: AppTheme.textGrey,
                          height: 1.4,
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                    FadeSlideIn(
                      delay: const Duration(milliseconds: 230),
                      offset: const Offset(0, 0.04),
                      child: const _FeatureRow(
                        icon: Icons.monetization_on_outlined,
                        title: 'Earn recycling points',
                        subtitle: 'Every kilogram you recycle counts.',
                        color: AppTheme.orange,
                      ),
                    ),
                    FadeSlideIn(
                      delay: const Duration(milliseconds: 300),
                      offset: const Offset(0, 0.04),
                      child: const _FeatureRow(
                        icon: Icons.local_shipping_outlined,
                        title: 'Request a free pickup',
                        subtitle: 'Track our collection buses live.',
                        color: AppTheme.blue,
                      ),
                    ),
                    FadeSlideIn(
                      delay: const Duration(milliseconds: 370),
                      offset: const Offset(0, 0.04),
                      child: const _FeatureRow(
                        icon: Icons.insights_outlined,
                        title: 'See your area progress',
                        subtitle: 'Know how well your locality recycles.',
                        color: AppTheme.violet,
                      ),
                    ),
                    const SizedBox(height: 28),
                    FadeSlideIn(
                      delay: const Duration(milliseconds: 440),
                      child: PrimaryButton(
                        label: 'Get Started',
                        icon: Icons.arrow_forward,
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const SignupScreen(),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    FadeSlideIn(
                      delay: const Duration(milliseconds: 510),
                      child: SecondaryButton(
                        label: 'Login',
                        icon: Icons.login,
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const LoginScreen(),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    FadeSlideIn(
                      delay: const Duration(milliseconds: 580),
                      child: TextButton.icon(
                        onPressed: () => _showDemoAccounts(context),
                        icon: const Icon(Icons.info_outline, size: 18),
                        label: const Text('View demo login details'),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showDemoAccounts(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return const SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Demo accounts',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textDark,
                  ),
                ),
                SizedBox(height: 14),
                _DemoAccountRow(
                  title: 'User',
                  email: 'user@test.com',
                  password: '123456',
                ),
                _DemoAccountRow(
                  title: 'Admin',
                  email: 'admin@test.com',
                  password: 'admin123',
                ),
                SizedBox(height: 10),
                Text(
                  'All data is stored in memory, so the app always starts '
                  'with the same sample data.',
                  style: TextStyle(fontSize: 12.5, color: AppTheme.textGrey),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _FeatureRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;

  const _FeatureRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.color = AppTheme.primaryGreen,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppTheme.smallRadius),
              border: Border.all(
                color: color.withValues(alpha: 0.3),
                width: 1,
              ),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textDark,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppTheme.textGrey,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DemoAccountRow extends StatelessWidget {
  final String title;
  final String email;
  final String password;

  const _DemoAccountRow({
    required this.title,
    required this.email,
    required this.password,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.backgroundLight,
        borderRadius: BorderRadius.circular(AppTheme.smallRadius),
      ),
      child: Row(
        children: [
          Icon(
            title == 'Admin' ? Icons.admin_panel_settings : Icons.person,
            color: AppTheme.primaryGreen,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textDark,
                  ),
                ),
                Text(
                  '$email  /  $password',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppTheme.textGrey,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
