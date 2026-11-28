import 'package:flutter/material.dart';

import '../../models/waste_record.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../common/status_chip.dart';

/// One waste entry - used by the history screen, the user details screen
/// and the admin verification screen.
class WasteRecordCard extends StatelessWidget {
  final WasteRecord record;

  /// Shows the name of the user (admin screens only).
  final bool showUser;

  /// Shows the description (admin verification screen).
  final bool showDescription;

  /// Buttons shown at the bottom of the card (verify / reject).
  final Widget? actions;

  const WasteRecordCard({
    super.key,
    required this.record,
    this.showUser = false,
    this.showDescription = false,
    this.actions,
  });

  @override
  Widget build(BuildContext context) {
    final color = record.category.color;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppTheme.smallRadius),
                  ),
                  child: Icon(record.category.icon, color: color, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        record.category.label,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textDark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        showUser
                            ? '${record.userName} - ${record.area}'
                            : Format.date(record.date),
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppTheme.textGrey,
                        ),
                      ),
                    ],
                  ),
                ),
                StatusChip(
                  label: record.status.label,
                  color: record.status.color,
                  icon: record.status.icon,
                  small: true,
                ),
              ],
            ),
            if (showDescription && record.description.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                record.description,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppTheme.textGrey,
                  height: 1.35,
                ),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                _smallStat(
                  icon: Icons.scale_outlined,
                  text: Format.weight(record.weightKg),
                ),
                const SizedBox(width: 16),
                _smallStat(
                  icon: Icons.stars_outlined,
                  text: '${record.pointsEarned} points',
                  color: AppTheme.warningOrange,
                ),
                const Spacer(),
                if (record.photoName != null)
                  Icon(Icons.photo_camera_outlined, size: 16, color: color),
              ],
            ),
            if (actions != null) ...[
              const SizedBox(height: 12),
              // Wrap instead of Row so the buttons reflow on narrow screens.
              Align(
                alignment: Alignment.centerRight,
                child: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 10,
                  runSpacing: 8,
                  children: [actions!],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _smallStat({
    required IconData icon,
    required String text,
    Color color = AppTheme.textGrey,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: color),
        const SizedBox(width: 4),
        Text(
          text,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: color == AppTheme.textGrey ? AppTheme.textDark : color,
          ),
        ),
      ],
    );
  }
}
