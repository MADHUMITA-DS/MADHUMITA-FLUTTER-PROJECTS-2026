import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../core/theme/app_theme.dart';

/// Soft ambient background blobs that drift slowly behind frosted cards, so
/// the `BackdropFilter` inside [GlassCard] actually has something to blur.
/// Size, color and positions are deliberately subtle — low opacity, no motion
/// for reduced-motion users.
class GlassBackdrop extends StatelessWidget {
  const GlassBackdrop({
    super.key,
    this.animation,
    this.palette = const [
      AppColors.primaryBlue,
      AppColors.accentOrange,
      AppColors.successGreen,
    ],
  });

  /// Optional repeating controller that makes the blobs drift gently.
  /// When null the decoration is static (tests / reduced-motion-safe).
  final Animation<double>? animation;

  final List<Color> palette;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: animation ?? const AlwaysStoppedAnimation(0.5),
          builder: (context, _) {
            final v = animation?.value ?? 0.5;
            final drift = (v - 0.5) * 18;
            return Stack(
              children: [
                Positioned(
                  top: -140.h + drift,
                  right: -90.w,
                  child: _blob(280.w, _color(0, 0.16)),
                ),
                Positioned(
                  bottom: 160.h,
                  left: -130.w + drift * -1,
                  child: _blob(250.w, _color(1, 0.13)),
                ),
                Positioned(
                  top: 260.h,
                  right: -70.w + drift,
                  child: _blob(180.w, _color(2, 0.11)),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Color _color(int index, double alpha) =>
      palette[index % palette.length].withValues(alpha: alpha);

  Widget _blob(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
      ),
    );
  }
}

/// Frosted-glass card surface used across the app: blurs the [GlassBackdrop]
/// behind it, tints the card translucent white and adds a hairline glass
/// border. Use in place of plain `Container(color: cardSurface)` containers.
///
/// [onTap] adds a gentle press-down "squish" so tappable cards feel alive
/// without needing heavyweight animations.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding,
    this.radius = 24,
    this.tint,
    this.borderAlpha = 0.55,
    this.blur = 16,
    this.shadowAlpha = 0.12,
    this.borderColor,
    this.onTap,
    this.margin,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double radius;
  final Color? tint;
  final double borderAlpha;
  final double blur;
  final double shadowAlpha;
  final Color? borderColor;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(radius);
    final surface =
        tint ?? Colors.white.withValues(alpha: 0.55);

    final glass = ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: Container(
          padding: padding ?? EdgeInsets.zero,
          decoration: BoxDecoration(
            color: surface,
            borderRadius: borderRadius,
            border: Border.all(
              color: (borderColor ?? Colors.white)
                  .withValues(alpha: borderAlpha),
              width: 1,
            ),
          ),
          child: child,
        ),
      ),
    );

    Widget result = Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryBlue.withValues(alpha: shadowAlpha),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: glass,
    );

    if (onTap != null) {
      result = _PressSquish(onTap: onTap!, child: result);
    }
    return result;
  }
}

/// Wraps [child] with a subtle scale-down while pressed (2% — barely
/// noticeable, but makes interactive cards respond to touch).
class _PressSquish extends StatefulWidget {
  const _PressSquish({required this.onTap, required this.child});

  final VoidCallback onTap;
  final Widget child;

  @override
  State<_PressSquish> createState() => _PressSquishState();
}

class _PressSquishState extends State<_PressSquish> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.985 : 1,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}