import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/booking.dart';
import '../providers/booking_provider.dart';
import '../services/parking_service.dart';
import '../utils/constants.dart';
import 'booking_tile.dart';
import 'confirm_dialog.dart';
import 'empty_state.dart';

/// Shared booking list widget used inside both the home tab and the
/// standalone booking history screen.
class BookingHistoryView extends StatefulWidget {
  const BookingHistoryView({super.key});

  @override
  State<BookingHistoryView> createState() => _BookingHistoryViewState();
}

class _BookingHistoryViewState extends State<BookingHistoryView> {
  String _filter = 'All';

  @override
  Widget build(BuildContext context) {
    final bookingProvider = context.watch<BookingProvider>();
    final parkingService = context.read<ParkingService>();
    final bookings = _filtered(bookingProvider);

    return Column(
      children: [
        // Filter chips
        SizedBox(
          height: 50,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(
              horizontal: AppNumbers.paddingMedium,
            ),
            children: [
              'All',
              'Upcoming',
              'Active',
              'Completed',
              'Cancelled',
            ].map((label) {
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(label),
                  selected: _filter == label,
                  selectedColor: Theme.of(context).colorScheme.primary,
                  labelStyle: TextStyle(
                    color: _filter == label
                        ? Theme.of(context).colorScheme.onPrimary
                        : Theme.of(context).colorScheme.onSurface,
                    fontWeight: _filter == label
                        ? FontWeight.w600
                        : FontWeight.normal,
                  ),
                  checkmarkColor: Theme.of(context).colorScheme.onPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                      AppNumbers.radiusSmall,
                    ),
                  ),
                  onSelected: (_) => setState(() => _filter = label),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 4),

        // List
        Expanded(
          child: bookings.isEmpty
              ? _emptyState(_filter)
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: 24),
                  itemCount: bookings.length,
                  itemBuilder: (context, index) {
                    final booking = bookings[index];
                    final location =
                        parkingService.tryGet(booking.locationId);
                    final slotLabel = booking.slotId.split('s').last;
                    return BookingTile(
                      booking: booking,
                      locationName: location?.name ?? 'Parking location',
                      slotLabel: slotLabel,
                      vehicleLabel: 'Vehicle',
                      onCancel: booking.status == BookingStatus.upcoming
                          ? () => _confirmCancel(bookingProvider, booking)
                          : null,
                    );
                  },
                ),
        ),
      ],
    );
  }

  List<Booking> _filtered(BookingProvider provider) {
    switch (_filter) {
      case 'Upcoming':
        return provider.upcoming;
      case 'Active':
        return provider.active;
      case 'Completed':
        return provider.completed;
      case 'Cancelled':
        return provider.cancelled;
      case 'All':
      default:
        return provider.bookings;
    }
  }

  Widget _emptyState(String filter) {
    return EmptyState(
      icon: Icons.book_outlined,
      title: filter == 'All'
          ? AppStrings.noBookings
          : 'No $filter bookings',
      subtitle:
          'Your $filter bookings will appear here. Book a parking slot to get started.',
    );
  }

  Future<void> _confirmCancel(
    BookingProvider provider,
    Booking booking,
  ) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Cancel booking?',
      message:
          'Cancel booking ${booking.id}? The slot will be released for others.',
      confirmLabel: 'Cancel Booking',
      cancelLabel: 'Keep',
    );
    if (confirmed) {
      await provider.cancelBooking(booking);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Booking cancelled')),
        );
      }
    }
  }
}