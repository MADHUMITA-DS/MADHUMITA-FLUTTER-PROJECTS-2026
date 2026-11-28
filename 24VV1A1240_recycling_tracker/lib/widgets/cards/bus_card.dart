import 'package:flutter/material.dart';

import '../../models/recycling_bus.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../common/ring_progress.dart';
import '../common/status_chip.dart';

/// Recycling bus card used on the user "Bus Tracker" and the admin buses screen.
class BusCard extends StatelessWidget {
  final RecyclingBus bus;
  final VoidCallback? onTap;
  final Widget? actions;

  const BusCard({super.key, required this.bus, this.onTap, this.actions});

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
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: bus.status.color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(AppTheme.smallRadius),
                    ),
                    child: Icon(
                      Icons.local_shipping_outlined,
                      color: bus.status.color,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Bus ${bus.busNumber}',
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textDark,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          bus.driverName,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppTheme.textGrey,
                          ),
                        ),
                      ],
                    ),
                  ),
                  StatusChip(
                    label: bus.status.label,
                    color: bus.status.color,
                    icon: bus.status.icon,
                    small: true,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _line(Icons.location_on_outlined, bus.area),
              const SizedBox(height: 6),
              _line(
                Icons.schedule_outlined,
                'Next pickup: ${Format.dateTime(bus.nextPickup)}',
              ),
              const SizedBox(height: 12),
              ProgressBarRow(
                label: 'Capacity used',
                ratio: bus.loadRatio,
                color: bus.status.color,
                trailing:
                    '${bus.loadLabel} (${(bus.loadRatio * 100).round()}%)',
              ),
              if (actions != null) ...[const SizedBox(height: 12), actions!],
            ],
          ),
        ),
      ),
    );
  }

  Widget _line(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppTheme.primaryGreen),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 13, color: AppTheme.textDark),
          ),
        ),
      ],
    );
  }
}
