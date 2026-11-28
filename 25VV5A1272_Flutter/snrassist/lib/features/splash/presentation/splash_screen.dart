import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/presentation/role_selection_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  /// One-shot entrance for the logo, text and CTA.
  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  )..forward();

  /// Slow ambient loop that keeps the screen "alive".
  late final AnimationController _ambient = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3000),
  )..repeat(reverse: true);

  late final Animation<double> _logoIn = CurvedAnimation(
    parent: _enter,
    curve: Curves.easeOutBack,
  );

  late final Animation<double> _textIn = CurvedAnimation(
    parent: _enter,
    curve: const Interval(0.15, 0.85, curve: Curves.easeOutCubic),
  );

  late final Animation<double> _ctaIn = CurvedAnimation(
    parent: _enter,
    curve: const Interval(0.5, 1.0, curve: Curves.easeOut),
  );

  late final Animation<double> _glowPulse = CurvedAnimation(
    parent: _ambient,
    curve: Curves.easeInOut,
  );

  @override
  void dispose() {
    _enter.dispose();
    _ambient.dispose();
    super.dispose();
  }

  void _goNext() {
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 350),
        pageBuilder: (_, _, _) => const RoleSelectionScreen(),
        transitionsBuilder: (_, animation, _, child) {
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.04),
                end: Offset.zero,
              ).animate(
                CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
              ),
              child: child,
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundTint,
      body: Stack(
        children: [
          _buildDecorations(),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: IntrinsicHeight(
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 28.w,
                          vertical: 16.h,
                        ),
                        child: Column(
                          children: [
                            const Spacer(),
                  FadeTransition(
                    opacity: _textIn,
                    child: ScaleTransition(
                      scale: Tween<double>(begin: 0.72, end: 1.0)
                          .animate(_logoIn),
                      child: _buildLogoBlock(),
                    ),
                  ),
                  SizedBox(height: 28.h),
                  FadeTransition(
                    opacity: _textIn,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, 0.08),
                        end: Offset.zero,
                      ).animate(_textIn),
                      child: Text(
                        'Care for your family, one tap at a time.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.deepSlateBlue,
                            ),
                      ),
                    ),
                  ),
                  SizedBox(height: 12.h),
                  FadeTransition(
                    opacity: _textIn,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, 0.08),
                        end: Offset.zero,
                      ).animate(_textIn),
                      child: Text(
                        'Medicines on time, live location shared with family, '
                        'and instant help when it matters.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color:
                                  AppColors.deepSlateBlue.withValues(alpha: 0.7),
                              height: 1.5,
                            ),
                      ),
                    ),
                  ),
                  const Spacer(),
                  FadeTransition(
                    opacity: _ctaIn,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, 0.2),
                        end: Offset.zero,
                      ).animate(_ctaIn),
                      child: _buildGetStartedButton(),
                    ),
                  ),
                  SizedBox(height: 24.h),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogoBlock() {
    return SizedBox(
      width: 250.w,
      height: 250.w,
      child: Stack(
        alignment: Alignment.center,
        children: [
          FadeTransition(
            opacity: Tween<double>(begin: 0.35, end: 0.8).animate(_glowPulse),
            child: Container(
              width: 246.w,
              height: 246.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  center: const Alignment(0, 0),
                  radius: 0.55,
                  colors: [
                    AppColors.primaryBlue.withValues(alpha: 0.14),
                    AppColors.primaryBlue.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
          Container(
            padding: EdgeInsets.all(26.w),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primaryBlue.withValues(alpha: 0.06),
              border: Border.all(
                color: AppColors.primaryBlue.withValues(alpha: 0.12),
                width: 1,
              ),
            ),
            child: ScaleTransition(
              scale: Tween<double>(begin: 1.0, end: 1.045).animate(
                CurvedAnimation(parent: _ambient, curve: Curves.easeInOut),
              ),
              child: Image.asset(
                AppConstants.logoAsset,
                width: 176.w,
                fit: BoxFit.contain,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGetStartedButton() {
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: _goNext,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primaryBlue,
          foregroundColor: Colors.white,
          padding: EdgeInsets.symmetric(vertical: 20.h),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18.r),
          ),
          elevation: 4,
          shadowColor: AppColors.primaryBlue.withValues(alpha: 0.45),
        ),
        icon: Icon(Icons.arrow_forward_rounded, size: 22.sp),
        label: Text(
          'Get Started',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
        ),
      ),
    );
  }

  Widget _buildDecorations() {
    return Positioned.fill(
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _ambient,
          builder: (context, _) {
            final drift = (_ambient.value - 0.5) * 16;
            return Stack(
              children: [
                Positioned(
                  top: -120.h + drift,
                  right: -80.w - drift,
                  child: _decorBlob(
                    260.w,
                    AppColors.primaryBlue.withValues(alpha: 0.05),
                  ),
                ),
                Positioned(
                  bottom: -140.h + drift,
                  left: -100.w + drift,
                  child: _decorBlob(
                    240.w,
                    AppColors.accentOrange.withValues(alpha: 0.04),
                  ),
                ),
                Positioned(
                  top: 300.h - drift * 1.4,
                  right: -60.w + drift,
                  child: _decorBlob(
                    120.w,
                    AppColors.successGreen.withValues(alpha: 0.04),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _decorBlob(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
      ),
    );
  }
}