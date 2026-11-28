import 'package:flutter/material.dart';
import '../models/parking_location.dart';
import '../utils/constants.dart';
import '../utils/formatters.dart';
import 'rating_stars.dart';

class ParkingCard extends StatelessWidget {
  final ParkingLocation location;
  final VoidCallback? onTap;

  const ParkingCard({super.key, required this.location, this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isOpen = location.isOpen;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppNumbers.radiusMedium),
      child: Card(
        margin: const EdgeInsets.only(
          left: AppNumbers.paddingMedium,
          right: AppNumbers.paddingMedium,
          bottom: AppNumbers.paddingMedium,
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppNumbers.paddingMedium),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Icon
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight.withAlpha(80),
                      borderRadius: BorderRadius.circular(AppNumbers.radiusSmall),
                    ),
                    child: const Icon(
                      Icons.local_parking,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          location.name,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          location.address,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            _InfoChip(
                              icon: Icons.near_me_outlined,
                              label: Formatters.distance(location.distanceKm),
                            ),
                            const SizedBox(width: 8),
                            RatingStars(
                              rating: location.rating,
                              size: 13,
                              showValue: true,
                            ),
                            const SizedBox(width: 8),
                            _InfoChip(
                              icon: Icons.currency_rupee,
                              label:
                                  '${location.pricePerHour.toStringAsFixed(0)}${AppStrings.perHour}',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Availability bar
              Row(
                children: [
                  Expanded(
                    child: _AvailabilityBar(
                      available: location.availableSlots,
                      total: location.totalSlots,
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Open/closed status
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: isOpen
                          ? AppColors.success.withAlpha(20)
                          : AppColors.error.withAlpha(20),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      isOpen ? AppStrings.open : AppStrings.closed,
                      style: TextStyle(
                        color: isOpen ? AppColors.success : AppColors.error,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _InfoChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.textSecondary),
          const SizedBox(width: 3),
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _AvailabilityBar extends StatelessWidget {
  final int available;
  final int total;

  const _AvailabilityBar({required this.available, required this.total});

  @override
  Widget build(BuildContext context) {
    final double percent = total == 0 ? 0 : available / total;
    final Color color = percent > 0.5
        ? AppColors.success
        : percent > 0.2
            ? AppColors.warning
            : AppColors.error;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 6,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: percent.clamp(0.0, 1.0),
              backgroundColor: AppColors.divider,
              color: color,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '$available of $total ${AppStrings.availableSlots}',
          style: TextStyle(
            fontSize: 12,
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
