import 'package:flutter/material.dart';

import '../database/database_helper.dart';
import '../models/booking.dart';
import '../theme/app_colors.dart';
import 'chat_screen.dart';

class MyBookingsScreen extends StatefulWidget {
  const MyBookingsScreen({super.key});

  @override
  State<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends State<MyBookingsScreen> {
  List<Booking> _bookings = [];
  bool _isLoading = true;
  Object? _error;

  @override
  void initState() {
    super.initState();
    loadBookings();
  }

  Future<void> loadBookings() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final bookings = await DatabaseHelper.instance
          .getBookingsForCurrentUser();
      if (!mounted) return;
      setState(() {
        _bookings = bookings;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _isLoading = false;
      });
    }
  }

  bool _isPast(Booking booking) {
    if (booking.isCancelled) return true;
    final date = booking.date.toLowerCase().trim();
    final now = DateTime.now();
    DateTime? parsed;
    if (date == 'today') {
      parsed = DateTime(now.year, now.month, now.day);
    } else if (date == 'tomorrow') {
      parsed = DateTime(now.year, now.month, now.day + 1);
    } else {
      parsed = DateTime.tryParse(booking.date);
    }
    if (parsed == null) return false;
    final timeMatch = RegExp(
      r'^(\d{1,2}):(\d{2})\s*(AM|PM)$',
      caseSensitive: false,
    ).firstMatch(booking.time.trim());
    if (timeMatch != null) {
      var hour = int.parse(timeMatch.group(1)!);
      final minute = int.parse(timeMatch.group(2)!);
      final period = timeMatch.group(3)!.toUpperCase();
      if (period == 'PM' && hour != 12) hour += 12;
      if (period == 'AM' && hour == 12) hour = 0;
      parsed = DateTime(parsed.year, parsed.month, parsed.day, hour, minute);
    }
    return parsed.isBefore(now);
  }

  @override
  Widget build(BuildContext context) {
    final upcoming = _bookings.where((booking) => !_isPast(booking)).toList();
    final past = _bookings.where(_isPast).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('My Bookings')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? _MessageState(
              message: 'Unable to load bookings.',
              actionLabel: 'Try again',
              onAction: loadBookings,
            )
          : RefreshIndicator(
              onRefresh: loadBookings,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                children: [
                  if (_bookings.isEmpty)
                    const _EmptyBookings()
                  else ...[
                    _section(
                      'Upcoming',
                      upcoming,
                      empty: 'No upcoming bookings.',
                    ),
                    const SizedBox(height: 24),
                    _section('Past', past, empty: 'No past bookings.'),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _section(
    String title,
    List<Booking> bookings, {
    required String empty,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        if (bookings.isEmpty)
          Text(empty, style: const TextStyle(color: AppColors.textMuted))
        else
          ...bookings.map(_bookingCard),
      ],
    );
  }

  Widget _bookingCard(Booking booking) {
    final cancelled = booking.isCancelled;
    return Card(
      color: AppColors.sky.withValues(alpha: 0.55),
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.all(14),
        title: Text(
          booking.driverName,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            '${booking.fromLocation} → ${booking.toLocation}\n'
            '${booking.date} · ${booking.time}\n'
            '${booking.seatsBooked} seat(s) · ₹${booking.totalPrice.toStringAsFixed(0)}',
          ),
        ),
        trailing: DecoratedBox(
          decoration: BoxDecoration(
            color: cancelled
                ? AppColors.error.withValues(alpha: 0.1)
                : Colors.white.withValues(alpha: 0.8),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            child: Text(
              booking.status,
              style: TextStyle(
                color: cancelled ? AppColors.error : AppColors.primary,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
          ),
        ),
        onTap: () async {
          await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => BookingDetailsScreen(booking: booking),
            ),
          );
          if (mounted) await loadBookings();
        },
      ),
    );
  }
}

class _EmptyBookings extends StatelessWidget {
  const _EmptyBookings();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 72),
      child: Column(
        children: [
          Icon(
            Icons.bookmark_border_rounded,
            size: 48,
            color: AppColors.primary,
          ),
          SizedBox(height: 14),
          Text(
            'No bookings yet',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 6),
          Text(
            'Your confirmed rides will appear here.',
            style: TextStyle(color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}

class BookingDetailsScreen extends StatefulWidget {
  final Booking booking;

  const BookingDetailsScreen({super.key, required this.booking});

  @override
  State<BookingDetailsScreen> createState() => _BookingDetailsScreenState();
}

class _BookingDetailsScreenState extends State<BookingDetailsScreen> {
  bool _isCancelling = false;
  bool _isOpeningChat = false;

  Future<void> _chatWithDriver() async {
    setState(() => _isOpeningChat = true);
    try {
      final ride = await DatabaseHelper.instance.getRideById(
        widget.booking.rideId,
      );
      if (ride == null) {
        throw StateError('The booked ride is no longer available.');
      }
      final driver = await DatabaseHelper.instance.getUserById(ride.userId);
      if (driver == null) {
        throw StateError(
          "This ride's driver is not a registered local demo account.",
        );
      }
      final conversation = await DatabaseHelper.instance.startConversation(
        contactId: driver.id,
        rideId: ride.id,
      );
      if (!mounted) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) =>
              ChatConversationScreen(conversationId: conversation.id),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Unable to open chat: $error')));
    } finally {
      if (mounted) setState(() => _isOpeningChat = false);
    }
  }

  Future<void> _cancelBooking() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cancel booking?'),
        content: const Text('Are you sure you want to cancel this booking?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep Booking'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Cancel Booking'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _isCancelling = true);
    try {
      final booking = await DatabaseHelper.instance.cancelBooking(
        widget.booking.id!,
      );
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Booking cancelled'),
          content: const Text('Your booked seats have been restored.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Done'),
            ),
          ],
        ),
      );
      if (!mounted) return;
      Navigator.of(context).pop(booking);
    } catch (error) {
      if (!mounted) return;
      setState(() => _isCancelling = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to cancel booking: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final booking = widget.booking;
    return Scaffold(
      appBar: AppBar(title: const Text('Booking Details')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _row('Booking ID', '${booking.id}'),
          _row('Driver', booking.driverName),
          _row('Vehicle', booking.vehicle),
          _row('Pickup', booking.fromLocation),
          _row('Drop-off', booking.toLocation),
          _row('Date', booking.date),
          _row('Time', booking.time),
          _row('Seats booked', '${booking.seatsBooked}'),
          _row('Price per seat', '₹${booking.pricePerSeat.toStringAsFixed(0)}'),
          _row('Total amount', '₹${booking.totalPrice.toStringAsFixed(0)}'),
          _row('Status', booking.status),
          const SizedBox(height: 20),
          if (!booking.isCancelled)
            OutlinedButton.icon(
              onPressed: _isOpeningChat ? null : _chatWithDriver,
              icon: _isOpeningChat
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.chat_bubble_outline_rounded),
              label: const Text('Chat with driver'),
            ),
          if (!booking.isCancelled)
            ElevatedButton(
              onPressed: _isCancelling ? null : _cancelBooking,
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
              child: _isCancelling
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Cancel Booking'),
            ),
        ],
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(color: AppColors.textMuted),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageState extends StatelessWidget {
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _MessageState({required this.message, this.actionLabel, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(message, style: const TextStyle(color: AppColors.textMuted)),
          if (actionLabel != null) ...[
            const SizedBox(height: 12),
            TextButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    );
  }
}
