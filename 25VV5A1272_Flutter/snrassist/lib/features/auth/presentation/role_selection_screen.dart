import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/enums.dart';
import 'auth_screen.dart';

class RoleSelectionScreen extends StatefulWidget {
  const RoleSelectionScreen({super.key});

  @override
  State<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends State<RoleSelectionScreen>
    with TickerProviderStateMixin {
  /// One-shot staggered entrance.
  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 850),
  )..forward();

  /// Slow ambient drift for the background shapes.
  late final AnimationController _ambient = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  )..repeat(reverse: true);

  Animation<double> _interval(double start, [double end = 1.0]) {
    return CurvedAnimation(
      parent: _enter,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );
  }

  @override
  void dispose() {
    _enter.dispose();
    _ambient.dispose();
    super.dispose();
  }

  void _selectRole(BuildContext context, UserRole role) {
    Navigator.of(context).push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 400),
        pageBuilder: (_, _, _) => AuthScreen(selectedRole: role),
        transitionsBuilder: (_, animation, _, child) {
          return FadeTransition(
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
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.fromLTRB(24.w, 8.h, 24.w, 24.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(height: 8.h),
                  _buildHero(context),
                  SizedBox(height: 40.h),
                  _buildBuildIn(
                    _interval(0.25, 0.6),
                    _buildSectionTitle(context),
                  ),
                  SizedBox(height: 20.h),
                  _buildBuildIn(
                    _interval(0.4, 0.9),
                    _RoleCard(
                      icon: Icons.self_improvement_rounded,
                      accent: AppColors.primaryBlue,
                      title: 'I am a Senior',
                      subtitle: 'Track your medicines, share your location '
                          'and stay connected with your family.',
                      onTap: () => _selectRole(context, UserRole.senior),
                    ),
                  ),
                  SizedBox(height: 18.h),
                  _buildBuildIn(
                    _interval(0.55, 1.0),
                    _RoleCard(
                      icon: Icons.supervisor_account_rounded,
                      accent: AppColors.accentOrange,
                      title: 'I am a Caregiver / Admin',
                      subtitle: 'Monitor your loved one\u2019s meds, battery '
                          'and location, and be there when it matters.',
                      onTap: () => _selectRole(context, UserRole.caregiver),
                    ),
                  ),
                  SizedBox(height: 28.h),
                  _buildBuildIn(
                    _interval(0.7, 1.0),
                    _buildTrustFooter(context),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Fade + gentle rise-in used as the shared "living" entrance.
  Widget _buildBuildIn(Animation<double> animation, Widget child) {
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.06),
          end: Offset.zero,
        ).animate(animation),
        child: child,
      ),
    );
  }

  Widget _buildDecorations() {
    return Positioned.fill(
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _ambient,
          builder: (context, _) {
            final drift = (_ambient.value - 0.5) * 14;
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
                  top: 220.h - drift * 1.4,
                  left: -100.w + drift,
                  child: _decorBlob(
                    220.w,
                    AppColors.accentOrange.withValues(alpha: 0.04),
                  ),
                ),
                Positioned(
                  bottom: -140.h + drift,
                  right: -60.w + drift,
                  child: _decorBlob(
                    240.w,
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

  Widget _buildHero(BuildContext context) {
    return FadeTransition(
      opacity: _interval(0, 0.5),
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.04),
          end: Offset.zero,
        ).animate(_interval(0, 0.5)),
        child: Column(
          children: [
            Container(
              padding: EdgeInsets.all(24.w),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primaryBlue.withValues(alpha: 0.06),
              ),
              child: Image.asset(
                AppConstants.logoAsset,
                width: 160.w,
                fit: BoxFit.contain,
              ),
            ),
            SizedBox(height: 20.h),
            Text(
              'Care for your family, one tap at a time.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.deepSlateBlue,
                  ),
            ),
            SizedBox(height: 10.h),
            Text(
              'Medicines on time, live location and battery shared with family, '
              'and an instant alert whenever urgent help is needed.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.deepSlateBlue.withValues(alpha: 0.75),
                    height: 1.5,
                  ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Who is this app for?',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        SizedBox(height: 6.h),
        Text(
          'Pick the experience that fits you best.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.deepSlateBlue.withValues(alpha: 0.7),
              ),
        ),
      ],
    );
  }

  Widget _buildTrustFooter(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.lock_outline_rounded,
          size: 14.sp,
          color: AppColors.deepSlateBlue.withValues(alpha: 0.4),
        ),
        SizedBox(width: 6.w),
        Text(
          'Private & secure for your whole family',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.deepSlateBlue.withValues(alpha: 0.5),
              ),
        ),
      ],
    );
  }
}

class _RoleCard extends StatefulWidget {
  const _RoleCard({
    required this.icon,
    required this.accent,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color accent;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  State<_RoleCard> createState() => _RoleCardState();
}

class _RoleCardState extends State<_RoleCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: _pressed ? 0.975 : 1.0,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
      child: Material(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(22.r),
        elevation: 0,
        child: InkWell(
          onTap: widget.onTap,
          onTapDown: (_) => setState(() => _pressed = true),
          onTapCancel: () => setState(() => _pressed = false),
          onTapUp: (_) => setState(() => _pressed = false),
          borderRadius: BorderRadius.circular(22.r),
          splashColor: widget.accent.withValues(alpha: 0.08),
          highlightColor: widget.accent.withValues(alpha: 0.04),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: EdgeInsets.all(20.w),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22.r),
              border: Border.all(
                color: _pressed
                    ? widget.accent.withValues(alpha: 0.4)
                    : Colors.grey.shade200,
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryBlue
                      .withValues(alpha: _pressed ? 0.04 : 0.09),
                  blurRadius: _pressed ? 8 : 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 72.w,
                  height: 72.w,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        widget.accent.withValues(alpha: 0.16),
                        widget.accent.withValues(alpha: 0.06),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(20.r),
                  ),
                  child: Icon(widget.icon, size: 36.sp, color: widget.accent),
                ),
                SizedBox(width: 16.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.title,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.deepSlateBlue,
                              fontSize: 18.sp,
                            ),
                      ),
                      SizedBox(height: 6.h),
                      Text(
                        widget.subtitle,
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(
                              color: AppColors.deepSlateBlue
                                  .withValues(alpha: 0.7),
                              height: 1.4,
                            ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 6.w),
                AnimatedRotation(
                  turns: _pressed ? 0.06 : 0,
                  duration: const Duration(milliseconds: 120),
                  child: Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 18.sp,
                    color: widget.accent.withValues(alpha: 0.6),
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