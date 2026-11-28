import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app/routes.dart';
import '../../providers/auth_provider.dart';
import '../../providers/booking_provider.dart';
import '../../providers/parking_provider.dart';
import '../../models/booking.dart';
import '../../utils/constants.dart';
import '../../utils/formatters.dart';

class BookingConfirmationScreen extends StatelessWidget {
  final String bookingId;

  const BookingConfirmationScreen({super.key, required this.bookingId});

  @override
  Widget build(BuildContext context) {
    final bookingProvider = context.watch<BookingProvider>();
    final parkingProvider = context.watch<ParkingProvider>();
    final authProvider = context.watch<AuthProvider>();
    final booking = bookingProvider.getById(bookingId);
    final location = parkingProvider.getById(booking.locationId);
    final vehicle = authProvider.user?.vehicles
        .where((v) => v.id == booking.vehicleId)
        .firstOrNull;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppNumbers.paddingLarge),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 32),

              // Success icon
              Container(
                width: 96,
                height: 96,
                margin: EdgeInsets.zero,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.success.withAlpha(18),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_circle_rounded,
                  size: 72,
                  color: AppColors.success,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                AppStrings.bookingConfirmed,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.success,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Your slot has been reserved. Show this code at the parking entry.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 32),

              // QR placeholder
              Container(
                padding: const EdgeInsets.all(AppNumbers.paddingLarge),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(
                    AppNumbers.radiusMedium,
                  ),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(AppNumbers.paddingMedium),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(
                          AppNumbers.radiusSmall,
                        ),
                        border: Border.all(
                          color: AppColors.divider,
                          width: 1.5,
                        ),
                      ),
                      child: const Icon(
                        Icons.qr_code_2_rounded,
                        size: 120,
                        color: AppColors.primaryDark,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      booking.id,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Booking details
              _BookingDetailCard(booking: booking, locationName: location.name, vehicleLabel: vehicle?.displayName ?? 'Vehicle'),
              const SizedBox(height: 24),

              // Buttons
              ElevatedButton(
                onPressed: () => Navigator.of(context).pushNamed(
                  AppRoutes.bookingHistory,
                ),
                child: const Text(AppStrings.viewBooking),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => Navigator.of(context).pushNamedAndRemoveUntil(
                  AppRoutes.home,
                  (route) => false,
                ),
                child: const Text(AppStrings.backToHome),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BookingDetailCard extends StatelessWidget {
  final Booking booking;
  final String locationName;
  final String vehicleLabel;

  const _BookingDetailCard({
    required this.booking,
    required this.locationName,
    required this.vehicleLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppNumbers.paddingMedium),
        child: Column(
          children: [
            _Row(label: 'Parking', value: locationName),
            _Row(label: 'Slot', value: 'Slot ${booking.slotId.split('s').last}'),
            _Row(label: 'Date', value: Formatters.date(booking.date)),
            _Row(
              label: 'Time',
              value:
                  '${Formatters.time(booking.startTime)} · ${booking.durationHours}h',
            ),
            _Row(label: 'Vehicle', value: vehicleLabel),
            _Row(
              label: 'Amount',
              value: Formatters.currency(booking.totalAmount),
              highlight: true,
            ),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;

  const _Row({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: highlight
                  ? Theme.of(context).colorScheme.onSurface
                  : AppColors.textSecondary,
              fontSize: 14,
              fontWeight: highlight ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: highlight
                  ? Theme.of(context).colorScheme.primary
                  : Theme.of(context).colorScheme.onSurface,
              fontSize: 14,
              fontWeight: highlight ? FontWeight.bold : FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}