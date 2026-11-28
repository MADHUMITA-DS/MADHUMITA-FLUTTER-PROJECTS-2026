import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class AnimatedNoiseGauge extends StatelessWidget {
  final double decibel;
  final String status;
  final bool isMonitoring;
  final double size;
  final String unit;
  final double minScale;
  final double maxScale;
  final IconData? icon;
  final Color? customAccentColor;

  const AnimatedNoiseGauge({
    super.key,
    required this.decibel,
    required this.status,
    this.isMonitoring = false,
    this.size = 240,
    this.unit = 'dB SPL',
    this.minScale = 30.0,
    this.maxScale = 120.0,
    this.icon,
    this.customAccentColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final clamped = decibel.clamp(minScale, maxScale);
    final accentColor = customAccentColor ?? AppColors.getNoiseColor(decibel);

    return RepaintBoundary(
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: minScale, end: clamped),
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
        builder: (context, animatedValue, child) {
        return Stack(
          alignment: Alignment.center,
          children: [
            // Outer Pulsing Glow when active
            if (isMonitoring)
              TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0.96, end: 1.04),
                duration: const Duration(milliseconds: 1000),
                curve: Curves.easeInOut,
                builder: (context, scale, child) {
                  return Transform.scale(
                    scale: scale,
                    child: Container(
                      width: size + 16,
                      height: size + 16,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: accentColor.withValues(alpha: 0.22),
                            blurRadius: 24,
                            spreadRadius: 4,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),

            // Gauge Custom Painter
            CustomPaint(
              size: Size(size, size),
              painter: GaugePainter(
                value: animatedValue,
                color: accentColor,
                backgroundColor: isDark
                    ? AppColors.darkBorder.withValues(alpha: 0.4)
                    : AppColors.lightPeach.withValues(alpha: 0.6),
                minScale: minScale,
                maxScale: maxScale,
              ),
            ),

            // Center Content
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon ?? (isMonitoring ? Icons.graphic_eq_rounded : Icons.mic_none_rounded),
                  size: size * 0.12,
                  color: isMonitoring ? accentColor : AppColors.textSecondary,
                ),
                const SizedBox(height: 4),
                Text(
                  animatedValue >= 100
                      ? animatedValue.toStringAsFixed(0)
                      : (animatedValue >= 10
                          ? animatedValue.toStringAsFixed(1)
                          : animatedValue.toStringAsFixed(2)),
                  style: TextStyle(
                    fontSize: size * 0.20,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -1,
                    color: isDark ? AppColors.textPrimaryDark : AppColors.deepEspresso,
                  ),
                ),
                Text(
                  unit,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                    letterSpacing: 1.1,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: accentColor.withValues(alpha: 0.35),
                      width: 1,
                    ),
                  ),
                  child: Text(
                    status.toUpperCase(),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: accentColor,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    ),);
  }
}

class GaugePainter extends CustomPainter {
  final double value;
  final Color color;
  final Color backgroundColor;
  final double minScale;
  final double maxScale;

  GaugePainter({
    required this.value,
    required this.color,
    required this.backgroundColor,
    required this.minScale,
    required this.maxScale,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 12;
    const strokeWidth = 14.0;

    // Start at 135 degrees (bottom left) and sweep 270 degrees
    const startAngle = 135 * (math.pi / 180);
    const totalSweepAngle = 270 * (math.pi / 180);

    // Background track
    final bgPaint = Paint()
      ..color = backgroundColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      totalSweepAngle,
      false,
      bgPaint,
    );

    // Active sweep angle
    final progress = ((value - minScale) / (maxScale - minScale)).clamp(0.0, 1.0);
    final sweepAngle = totalSweepAngle * progress;

    final activePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    if (sweepAngle > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle,
        false,
        activePaint,
      );
    }

    // Tick marks
    final tickPaint = Paint()
      ..color = AppColors.deepEspresso.withValues(alpha: 0.12)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    const tickCount = 10;
    for (int i = 0; i <= tickCount; i++) {
      final tickAngle = startAngle + (totalSweepAngle * (i / tickCount));
      final outerR = radius - 12;
      final innerR = radius - 18;

      final startX = center.dx + outerR * math.cos(tickAngle);
      final startY = center.dy + outerR * math.sin(tickAngle);
      final endX = center.dx + innerR * math.cos(tickAngle);
      final endY = center.dy + innerR * math.sin(tickAngle);

      canvas.drawLine(Offset(startX, startY), Offset(endX, endY), tickPaint);
    }
  }

  @override
  bool shouldRepaint(covariant GaugePainter oldDelegate) {
    return oldDelegate.value != value ||
        oldDelegate.color != color ||
        oldDelegate.backgroundColor != backgroundColor;
  }
}
