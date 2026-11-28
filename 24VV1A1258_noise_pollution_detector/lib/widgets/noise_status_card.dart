import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Informational card displaying environmental category and safety advice
class NoiseStatusCard extends StatelessWidget {
  final double decibel;
  final String? status;
  final String? customTitle;
  final String? customDescription;
  final IconData? customIcon;
  final Color? customColor;

  const NoiseStatusCard({
    super.key,
    required this.decibel,
    this.status,
    this.customTitle,
    this.customDescription,
    this.customIcon,
    this.customColor,
  });

  String get _resolvedStatus {
    if (status != null && status!.isNotEmpty) return status!;
    if (decibel < 50.0) return 'LOW';
    if (decibel < 70.0) return 'MODERATE';
    if (decibel < 85.0) return 'HIGH';
    return 'VERY HIGH';
  }

  String get _description {
    if (customDescription != null) return customDescription!;
    if (decibel < 50.0) {
      return 'Safe acoustic environment. Ideal for focus, sleep, and relaxation.';
    } else if (decibel < 70.0) {
      return 'Normal conversational noise. Safe for prolonged daily exposure.';
    } else if (decibel < 85.0) {
      return 'Loud environment. Extended exposure can cause auditory fatigue.';
    } else {
      return 'Hazardous noise level! Risk of hearing impairment without ear protection.';
    }
  }

  IconData get _icon {
    if (customIcon != null) return customIcon!;
    if (decibel < 50.0) return Icons.check_circle_outline_rounded;
    if (decibel < 70.0) return Icons.info_outline_rounded;
    if (decibel < 85.0) return Icons.warning_amber_rounded;
    return Icons.report_problem_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = customColor ?? AppColors.getNoiseColor(decibel);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.whiteCard,
        borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
        border: Border.all(
          color: color.withValues(alpha: 0.35),
          width: 1.2,
        ),
        boxShadow: isDark ? [] : AppColors.cardShadow,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(_icon, color: color, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      (customTitle ?? _resolvedStatus).toUpperCase(),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: color,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '(${decibel.toStringAsFixed(1)} dB)',
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark
                            ? AppColors.textSecondaryDark
                            : AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  _description,
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark
                        ? AppColors.textSecondaryDark
                        : AppColors.textSecondary,
                    height: 1.4,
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
