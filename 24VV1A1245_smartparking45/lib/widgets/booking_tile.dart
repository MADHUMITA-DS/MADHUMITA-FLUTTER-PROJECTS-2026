import 'package:flutter/material.dart';
import '../../models/booking.dart';
import '../../utils/constants.dart';
import '../../utils/formatters.dart';

class BookingTile extends StatelessWidget {
  final Booking booking;
  final String locationName;
  final String slotLabel;
  final String vehicleLabel;
  final VoidCallback? onCancel;

  const BookingTile({
    super.key,
    required this.booking,
    required this.locationName,
    required this.slotLabel,
    required this.vehicleLabel,
    this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final canCancel =
        booking.status == BookingStatus.upcoming && onCancel != null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppNumbers.paddingMedium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    locationName,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                _StatusBadge(status: booking.status),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Booking ID: ${booking.id}',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _DetailItem(
                  icon: Icons.local_parking,
                  label: 'Slot $slotLabel',
                ),
                const SizedBox(width: 16),
                _DetailItem(
                  icon: Icons.directions_car_outlined,
                  label: vehicleLabel,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                _DetailItem(
                  icon: Icons.calendar_today_outlined,
                  label: Formatters.date(booking.date),
                ),
                const SizedBox(width: 16),
                _DetailItem(
                  icon: Icons.schedule,
                  label:
                      '${Formatters.time(booking.startTime)} · ${booking.durationHours}h',
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Text(
                  Formatters.currency(booking.totalAmount),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
                const Spacer(),
                if (canCancel)
                  TextButton.icon(
                    onPressed: onCancel,
                    icon: const Icon(
                      Icons.cancel_outlined,
                      size: 18,
                      color: AppColors.error,
                    ),
                    label: const Text(
                      'Cancel',
                      style: TextStyle(color: AppColors.error),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final BookingStatus status;

  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final color = _color(status);
    final label = _label(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withAlpha(18),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Color _color(BookingStatus status) {
    switch (status) {
      case BookingStatus.upcoming:
        return AppColors.primary;
      case BookingStatus.active:
        return AppColors.success;
      case BookingStatus.completed:
        return AppColors.textSecondary;
      case BookingStatus.cancelled:
        return AppColors.error;
    }
  }

  String _label(BookingStatus status) {
    switch (status) {
      case BookingStatus.upcoming:
        return 'Upcoming';
      case BookingStatus.active:
        return 'Active';
      case BookingStatus.completed:
        return 'Completed';
      case BookingStatus.cancelled:
        return 'Cancelled';
    }
  }
}

class _DetailItem extends StatelessWidget {
  final IconData icon;
  final String label;

  const _DetailItem({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: AppColors.textSecondary),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(fontSize: 13.5, color: AppColors.textSecondary),
        ),
      ],
    );
  }
}