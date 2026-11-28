import 'package:flutter/material.dart';
import '../../utils/constants.dart';
import '../../widgets/booking_history_view.dart';

class BookingsTab extends StatelessWidget {
  const BookingsTab({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              16,
              16,
              16,
              4,
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                AppStrings.bookingHistory,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const Expanded(child: BookingHistoryView()),
        ],
      ),
    );
  }
}