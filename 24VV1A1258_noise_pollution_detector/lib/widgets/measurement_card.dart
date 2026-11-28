import 'package:flutter/material.dart';
import '../models/noise_measurement.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'noise_status_badge.dart';

/// Card widget to display a single noise measurement record
class MeasurementCard extends StatelessWidget {
  final NoiseMeasurement measurement;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;

  const MeasurementCard({
    super.key,
    required this.measurement,
    this.onTap,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = AppColors.getNoiseColor(measurement.decibel);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.whiteCard,
        borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
          width: 1.2,
        ),
        boxShadow: isDark ? [] : AppColors.cardShadow,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
            child: Row(
              children: [
                // Decibel Value Pill
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                    border: Border.all(
                      color: color.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          measurement.decibel.toStringAsFixed(0),
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: color,
                          ),
                        ),
                        Text(
                          'dB',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: color.withValues(alpha: 0.8),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(width: 14),

                // Details Column
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          NoiseStatusBadge(
                            status: measurement.noiseLevel,
                            decibel: measurement.decibel,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            measurement.formattedTime,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: isDark
                                  ? AppColors.textPrimaryDark
                                  : AppColors.deepEspresso,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          Icon(
                            Icons.calendar_today_rounded,
                            size: 11,
                            color: isDark
                                ? AppColors.textSecondaryDark.withValues(alpha: 0.7)
                                : AppColors.textMuted,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            measurement.formattedDate,
                            style: TextStyle(
                              fontSize: 11,
                              color: isDark
                                  ? AppColors.textSecondaryDark
                                  : AppColors.textSecondary,
                            ),
                          ),
                          if (measurement.duration != null) ...[
                            const SizedBox(width: 8),
                            Text(
                              '• ${measurement.duration}s sample',
                              style: TextStyle(
                                fontSize: 11,
                                color: isDark
                                    ? AppColors.textSecondaryDark
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (measurement.locationName != null &&
                          measurement.locationName!.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            const Icon(
                              Icons.location_on_rounded,
                              size: 11,
                              color: AppColors.vibrationAmethyst,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                measurement.locationName!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: isDark
                                      ? AppColors.textSecondaryDark
                                      : AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),

                // Sync status and delete action
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      measurement.synced
                          ? Icons.cloud_done_rounded
                          : Icons.cloud_off_rounded,
                      size: 18,
                      color: measurement.synced
                          ? AppColors.statusSafe.withValues(alpha: 0.8)
                          : AppColors.statusModerate.withValues(alpha: 0.8),
                    ),
                    if (onDelete != null)
                      IconButton(
                        icon: const Icon(Icons.delete_outline_rounded, size: 20),
                        color: AppColors.statusHigh.withValues(alpha: 0.7),
                        onPressed: onDelete,
                        tooltip: 'Delete',
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
