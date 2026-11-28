import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app/routes.dart';
import '../../providers/parking_provider.dart';
import '../../utils/constants.dart';
import '../../utils/formatters.dart';
import '../../widgets/info_row.dart';
import '../../widgets/rating_stars.dart';

class ParkingDetailScreen extends StatefulWidget {
  final String locationId;

  const ParkingDetailScreen({super.key, required this.locationId});

  @override
  State<ParkingDetailScreen> createState() => _ParkingDetailScreenState();
}

class _ParkingDetailScreenState extends State<ParkingDetailScreen> {
  @override
  Widget build(BuildContext context) {
    final parkingProvider = context.watch<ParkingProvider>();
    final location = parkingProvider.getById(widget.locationId);

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.parkingDetails)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: AppNumbers.paddingLarge),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header with icon
            Padding(
              padding: const EdgeInsets.all(AppNumbers.paddingMedium),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight.withAlpha(80),
                      borderRadius: BorderRadius.circular(AppNumbers.radiusMedium),
                    ),
                    child: const Icon(
                      Icons.local_parking,
                      size: 36,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    location.name,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  RatingStars(
                    rating: location.rating,
                    size: 18,
                    showValue: true,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(
                        Icons.place_outlined,
                        size: 16,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          location.address,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Meta chips: distance, rating, price, status
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppNumbers.paddingMedium,
              ),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _MetaChip(
                    icon: Icons.near_me_outlined,
                    label: Formatters.distance(location.distanceKm),
                  ),
                  _MetaChip(
                    icon: Icons.star_outline_rounded,
                    label: location.rating.toStringAsFixed(1),
                    color: AppColors.warning,
                  ),
                  _MetaChip(
                    icon: Icons.currency_rupee,
                    label: '${location.pricePerHour.toStringAsFixed(0)}${AppStrings.perHour}',
                  ),
                  _MetaChip(
                    icon: location.isOpen
                        ? Icons.verified_outlined
                        : Icons.cancel_outlined,
                    label: location.isOpen ? AppStrings.open : AppStrings.closed,
                    color: location.isOpen
                        ? AppColors.success
                        : AppColors.error,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Availability summary
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppNumbers.paddingMedium,
              ),
              child: Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(AppNumbers.paddingMedium),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Availability',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          const Spacer(),
                          Text(
                            location.isOpen
                                ? 'Available now'
                                : 'Closed',
                            style: TextStyle(
                              color: location.isOpen
                                  ? AppColors.success
                                  : AppColors.error,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          _AvailabilityStat(
                            value: location.availableSlots,
                            label: 'Available',
                            color: AppColors.success,
                          ),
                          const SizedBox(width: 8),
                          _AvailabilityStat(
                            value: location.occupiedSlots,
                            label: 'Occupied',
                            color: AppColors.occupied,
                          ),
                          const SizedBox(width: 8),
                          _AvailabilityStat(
                            value: location.totalSlots,
                            label: 'Total',
                            color: AppColors.primary,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // Progress bar
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: location.totalSlots == 0
                              ? 0
                              : location.availableSlots / location.totalSlots,
                          minHeight: 8,
                          backgroundColor: AppColors.occupied.withAlpha(40),
                          color: AppColors.success,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Facilities
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppNumbers.paddingMedium,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Facilities',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: location.facilities.map((facility) {
                      return _FacilityChip(
                        label: facility,
                        icon: _facilityIcon(facility),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // About section
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppNumbers.paddingMedium,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'About',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    location.description,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 16),
                  InfoRow(
                    icon: Icons.timer_outlined,
                    label: 'Opening Hours',
                    value: location.openingHours,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      // Select slot button
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppNumbers.paddingMedium),
          child: ElevatedButton.icon(
            onPressed: location.availableSlots > 0
                ? () => Navigator.of(context).pushNamed(
                      AppRoutes.slotSelection,
                      arguments: widget.locationId,
                    )
                : null,
            icon: const Icon(Icons.local_parking),
            label: Text(
              location.availableSlots > 0
                  ? AppStrings.selectSlot
                  : 'No slots available',
            ),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(double.infinity, 52),
            ),
          ),
        ),
      ),
    );
  }

  IconData _facilityIcon(String facility) {
    final f = facility.toLowerCase();
    if (f.contains('cctv')) return Icons.videocam_outlined;
    if (f.contains('security')) return Icons.security_outlined;
    if (f.contains('ev')) return Icons.ev_station_outlined;
    if (f.contains('covered')) return Icons.roofing_outlined;
    if (f.contains('disabled')) return Icons.accessible_outlined;
    if (f.contains('24/7')) return Icons.schedule;
    return Icons.check_circle_outline;
  }
}

class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _MetaChip({required this.icon, required this.label, this.color = AppColors.primary});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _AvailabilityStat extends StatelessWidget {
  final int value;
  final String label;
  final Color color;

  const _AvailabilityStat({
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: color.withAlpha(10),
          borderRadius: BorderRadius.circular(AppNumbers.radiusSmall),
        ),
        child: Column(
          children: [
            Text(
              '$value',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FacilityChip extends StatelessWidget {
  final String label;
  final IconData icon;

  const _FacilityChip({required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppColors.primary),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}