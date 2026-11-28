import 'package:flutter/material.dart';
import '../../widgets/booking_history_view.dart';

class BookingHistoryScreen extends StatelessWidget {
  const BookingHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Booking History'),
      ),
      body: const BookingHistoryView(),
    );
  }
}