import 'package:flutter/material.dart';

import '../database/database_helper.dart';
import '../models/ride.dart';
import '../services/authentication.dart';
import '../services/session_controller.dart';
import '../theme/app_colors.dart';
import '../widgets/route_visual.dart';
import 'booking_confirmation_screen.dart';
import 'chat_screen.dart';
import 'post_ride_screen.dart';

// -----------------------------------------------------------------------
// RIDE DETAILS SCREEN
// -----------------------------------------------------------------------
class RideDetailsScreen extends StatelessWidget {
  final Ride ride;
  const RideDetailsScreen({super.key, required this.ride});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ride Details'),
        actions: [
          IconButton(
            tooltip: 'Edit ride',
            onPressed: ride.id == null ? null : () => _editRide(context),
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: 'Delete ride',
            onPressed: ride.id == null ? null : () => _deleteRide(context),
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Stack(
            children: [
              const RouteVisual(height: 190),
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(78, 26, 28, 26),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _routeLabel('Pickup', ride.fromLocation),
                      _routeLabel('Drop-off', ride.toLocation),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const _SectionHeading('Driver and vehicle'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: ride.avatarColor,
                    child: Text(
                      ride.initials,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ride.driverName,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          ride.vehicle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _ratingBadge(ride.rating),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          const _SectionHeading('Trip information'),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
              child: Column(
                children: [
                  _detailRow('Pickup', ride.fromLocation, Icons.trip_origin),
                  _detailRow(
                    'Drop-off',
                    ride.toLocation,
                    Icons.location_on_rounded,
                  ),
                  _detailRow(
                    'Date & Time',
                    '${ride.date} · ${ride.time}',
                    Icons.calendar_today_rounded,
                  ),
                  _detailRow(
                    'Seats Available',
                    '${ride.seatsAvailable}',
                    Icons.event_seat_rounded,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Price per seat',
                    style: TextStyle(fontSize: 14, color: AppColors.textDark),
                  ),
                  Text(
                    '₹${ride.price.toStringAsFixed(0)}',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 26),
          const _SectionHeading('Ready to ride?'),
          OutlinedButton.icon(
            onPressed: () => _chatWithDriver(context),
            icon: const Icon(Icons.chat_bubble_outline_rounded),
            label: const Text('Chat with driver'),
          ),
          const SizedBox(height: 8),
          ElevatedButton(
            onPressed: ride.id == null || ride.seatsAvailable == 0
                ? null
                : () => _showBookingConfirmation(context),
            child: Text(
              ride.seatsAvailable == 0 ? 'No seats available' : 'Book Seat',
            ),
          ),
        ],
      ),
    );
  }

  Widget _routeLabel(String label, String location) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
        ),
        const SizedBox(height: 3),
        Text(
          location,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ],
    );
  }

  Future<void> _showBookingConfirmation(BuildContext context) async {
    if (!await requireAuthentication(context) || !context.mounted) return;
    final seats = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => _BookingSheet(ride: ride),
    );
    if (seats == null || !context.mounted) return;
    try {
      final booking = await DatabaseHelper.instance.createBooking(
        rideId: ride.id!,
        seatsBooked: seats,
      );
      if (!context.mounted) return;
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => BookingConfirmationScreen(booking: booking),
        ),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to book this ride: $error')),
      );
    }
  }

  Future<void> _chatWithDriver(BuildContext context) async {
    if (!await requireAuthentication(context) || !context.mounted) return;
    final currentUserId = SessionController.instance.userId;
    if (ride.userId == currentUserId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You cannot start a chat with yourself.')),
      );
      return;
    }

    try {
      final driver = await DatabaseHelper.instance.getUserById(ride.userId);
      if (!context.mounted) return;
      if (driver == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'This ride’s driver is not a registered local demo account. Start a chat with another registered account from Chat.',
            ),
          ),
        );
        return;
      }
      final conversation = await DatabaseHelper.instance.startConversation(
        contactId: driver.id,
        rideId: ride.id,
      );
      if (!context.mounted) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) =>
              ChatConversationScreen(conversationId: conversation.id),
        ),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Unable to open chat: $error')));
    }
  }

  Future<void> _editRide(BuildContext context) async {
    if (!await requireAuthentication(context) || !context.mounted) return;
    final didEdit = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => PostRideScreen(ride: ride)));
    if (didEdit == true && context.mounted) {
      Navigator.of(context).pop(true);
    }
  }

  Future<void> _deleteRide(BuildContext context) async {
    if (!await requireAuthentication(context) || !context.mounted) return;
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete ride?'),
          content: const Text('This ride will be permanently removed.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
    if (shouldDelete != true || !context.mounted) return;

    try {
      await DatabaseHelper.instance.deleteRide(ride.id!);
      if (!context.mounted) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to delete this ride.')),
      );
    }
  }

  Widget _detailRow(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textMuted,
                ),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _ratingBadge(double rating) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.backgroundDeep,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.star_rounded, color: AppColors.accent, size: 16),
            const SizedBox(width: 3),
            Text(
              '$rating',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  final String text;

  const _SectionHeading(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
    );
  }
}

class _BookingSheet extends StatefulWidget {
  final Ride ride;

  const _BookingSheet({required this.ride});

  @override
  State<_BookingSheet> createState() => _BookingSheetState();
}

class _BookingSheetState extends State<_BookingSheet> {
  int _seats = 1;

  @override
  Widget build(BuildContext context) {
    final total = widget.ride.price * _seats;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Confirm Your Booking',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Text(
              widget.ride.driverName,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            Text('${widget.ride.fromLocation} → ${widget.ride.toLocation}'),
            Text('${widget.ride.date} · ${widget.ride.time}'),
            Text('₹${widget.ride.price.toStringAsFixed(0)} per seat'),
            Text('Seats available: ${widget.ride.seatsAvailable}'),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  onPressed: _seats > 1 ? () => setState(() => _seats--) : null,
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                Text(
                  '$_seats seat(s)',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                IconButton(
                  onPressed: _seats < widget.ride.seatsAvailable
                      ? () => setState(() => _seats++)
                      : null,
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ],
            ),
            Center(
              child: Text(
                'Total: ₹${total.toStringAsFixed(0)}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(_seats),
                child: const Text('Confirm Booking'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
