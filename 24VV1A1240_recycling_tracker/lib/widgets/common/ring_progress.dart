import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import 'animations.dart';

/// Circular progress chart used on the area tracker and reports screens.
class RingProgress extends StatelessWidget {
  /// 0 to 100. Values outside the range are clamped.
  final double percent;
  final String? label;
  final Color? color;
  final double size;

  const RingProgress({
    super.key,
    required this.percent,
    this.label,
    this.color,
    this.size = 150,
  });

  @override
  Widget build(BuildContext context) {
    final safePercent = percent.isNaN ? 0.0 : percent.clamp(0.0, 100.0);
    final ringColor = color ?? AppTheme.primaryGreen;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: size,
            height: size,
            // The ring sweeps from empty to full the first time it appears.
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: safePercent / 100),
              duration: AppMotion.slow,
              curve: AppMotion.enter,
              builder: (context, value, _) => CircularProgressIndicator(
                value: value,
                strokeWidth: size * 0.09,
                strokeCap: StrokeCap.round,
                backgroundColor: ringColor.withValues(alpha: 0.15),
                valueColor: AlwaysStoppedAnimation<Color>(ringColor),
              ),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CountUpText(
                Format.percent(safePercent),
                style: TextStyle(
                  fontSize: size * 0.2,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textDark,
                ),
              ),
              if (label != null)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    label!,
                    style: TextStyle(
                      fontSize: size * 0.08,
                      color: AppTheme.textGrey,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Horizontal progress bar with a title and a value on the right side.
class ProgressBarRow extends StatelessWidget {
  final String label;

  /// 0 to 1
  final double ratio;
  final Color color;

  /// Text shown on the right side, for example "68%" or "18.5 kg".
  final String trailing;

  const ProgressBarRow({
    super.key,
    required this.label,
    required this.ratio,
    this.trailing = '',
    this.color = AppTheme.primaryGreen,
  });

  @override
  Widget build(BuildContext context) {
    final safeRatio = math.min(1.0, math.max(0.0, ratio));
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textDark,
                  ),
                ),
              ),
              Text(
                trailing,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppTheme.textGrey,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: safeRatio),
              duration: AppMotion.slow,
              curve: AppMotion.enter,
              builder: (context, value, _) => LinearProgressIndicator(
                value: value,
                minHeight: 9,
                backgroundColor: color.withValues(alpha: 0.15),
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
