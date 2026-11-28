import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Commercial circular progress indicator with gradient stroke and glow
class CircularProgressRing extends StatelessWidget {
  final double percentage; // 0.0 to 1.0
  final double size;
  final double strokeWidth;
  final Widget? centerChild;
  final List<Color>? gradientColors;

  const CircularProgressRing({
    super.key,
    required this.percentage,
    this.size = 140,
    this.strokeWidth = 12,
    this.centerChild,
    this.gradientColors,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final clampedPercent = percentage.clamp(0.0, 1.0);

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0.0, end: clampedPercent),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (context, val, _) {
              return CustomPaint(
                size: Size(size, size),
                painter: _RingPainter(
                  progress: val,
                  strokeWidth: strokeWidth,
                  isDark: isDark,
                  colors: gradientColors ??
                      [
                        AppColors.forestEmerald,
                        AppColors.sage,
                        AppColors.mintSoft,
                      ],
                ),
              );
            },
          ),
          ?centerChild,
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  final double strokeWidth;
  final bool isDark;
  final List<Color> colors;

  _RingPainter({
    required this.progress,
    required this.strokeWidth,
    required this.isDark,
    required this.colors,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;

    // Background track
    final trackPaint = Paint()
      ..color = isDark ? const Color(0xFF1C2C22) : const Color(0xFFE8EFE9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0) return;

    // Gradient Progress Arc
    final rect = Rect.fromCircle(center: center, radius: radius);
    final sweepGradient = SweepGradient(
      colors: colors,
      startAngle: -math.pi / 2,
      endAngle: 3 * math.pi / 2,
      transform: const GradientRotation(-math.pi / 2),
    );

    final progressPaint = Paint()
      ..shader = sweepGradient.createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    const startAngle = -math.pi / 2;
    final sweepAngle = 2 * math.pi * progress;

    canvas.drawArc(rect, startAngle, sweepAngle, false, progressPaint);
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.isDark != isDark;
  }
}
