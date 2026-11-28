import 'package:flutter/material.dart';

import '../../models/recycling_area.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../common/ring_progress.dart';

/// Area summary used on the area tracker and the admin areas screen.
class AreaCard extends StatelessWidget {
  final RecyclingArea area;
  final VoidCallback? onTap;

  const AreaCard({super.key, required this.area, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppTheme.softGreen,
                      borderRadius: BorderRadius.circular(AppTheme.smallRadius),
                    ),
                    child: const Icon(
                      Icons.location_city_outlined,
                      color: AppTheme.primaryGreen,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          area.name,
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textDark,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${Format.number(area.population)} people - ${Format.number(area.households)} households',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppTheme.textGrey,
                          ),
                        ),
                      ],
                    ),
                  ),
                  RingProgress(percent: area.recyclingRate, size: 54),
                ],
              ),
              const SizedBox(height: 12),
              ProgressBarRow(
                label: 'Recycled',
                ratio: area.recyclingRate / 100,
                trailing: Format.percent(area.recyclingRate),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
