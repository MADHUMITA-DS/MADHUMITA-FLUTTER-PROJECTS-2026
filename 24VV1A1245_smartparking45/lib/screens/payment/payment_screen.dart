import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app/routes.dart';
import '../../models/payment.dart';
import '../../providers/auth_provider.dart';
import '../../providers/booking_provider.dart';
import '../../providers/parking_provider.dart';
import '../../utils/constants.dart';
import '../../utils/formatters.dart';

class PaymentScreen extends StatefulWidget {
  const PaymentScreen({super.key});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  PaymentMethod _method = PaymentMethod.upi;

  @override
  Widget build(BuildContext context) {
    final bookingProvider = context.watch<BookingProvider>();
    final parkingProvider = context.watch<ParkingProvider>();
    final authProvider = context.watch<AuthProvider>();
    final draft = bookingProvider.draft;

    if (draft == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Payment')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.info_outline,
                size: 48,
                color: AppColors.textHint,
              ),
              const SizedBox(height: 12),
              const Text(
                'No booking in progress.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () =>
                    Navigator.of(context).popUntil((r) => r.isFirst),
                child: const Text('Go Home'),
              ),
            ],
          ),
        ),
      );
    }

    final location = parkingProvider.getById(draft.locationId);
    final vehicle = authProvider.user?.vehicles
        .where((v) => v.id == draft.vehicleId)
        .firstOrNull;

    return Scaffold(
      appBar: AppBar(title: const Text('Payment')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: AppNumbers.paddingLarge),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Booking summary
            _SectionLabel('Booking Summary'),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppNumbers.paddingMedium,
              ),
              child: Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(AppNumbers.paddingMedium),
                  child: Column(
                    children: [
                      _SummaryRow(
                        label: 'Parking',
                        value: location.name,
                      ),
                      const SizedBox(height: 6),
                      _SummaryRow(
                        label: 'Slot',
                        value:
                            'Slot ${draft.slotId.split('s').last} · ${draft.durationHours}h',
                      ),
                      const SizedBox(height: 6),
                      _SummaryRow(
                        label: 'Date & time',
                        value:
                            '${Formatters.date(draft.date)}, ${Formatters.time(draft.startTime)}',
                      ),
                      const SizedBox(height: 6),
                      _SummaryRow(
                        label: 'Vehicle',
                        value: vehicle?.displayName ?? 'Vehicle',
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Payment methods
            _SectionLabel(AppStrings.selectPayment),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppNumbers.paddingMedium,
              ),
              child: Card(
                margin: EdgeInsets.zero,
                child: RadioGroup<PaymentMethod>(
                  groupValue: _method,
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _method = value);
                    }
                  },
                  child: Column(
                    children: PaymentMethod.values.map((method) {
                      return RadioListTile<PaymentMethod>(
                        value: method,
                        activeColor: AppColors.primary,
                        title: Text(method.label),
                        subtitle: method == PaymentMethod.upi
                            ? const Text('Pay via any UPI app')
                            : null,
                        secondary: Icon(
                          method.icon,
                          color: AppColors.primary,
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ),

            // Amount card
            _SectionLabel(AppStrings.totalAmount),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppNumbers.paddingMedium,
              ),
              child: Container(
                padding: const EdgeInsets.all(AppNumbers.paddingLarge),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primary, AppColors.primaryDark],
                  ),
                  borderRadius: BorderRadius.circular(
                    AppNumbers.radiusMedium,
                  ),
                ),
                child: Column(
                  children: [
                    const Text(
                      'Payable Amount',
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      Formatters.currency(bookingProvider.totalAmount),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Including ${Formatters.currency(bookingProvider.serviceFee)} service fee',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            if (bookingProvider.isProcessing)
              const Padding(
                padding: EdgeInsets.all(AppNumbers.paddingLarge),
                child: Column(
                  children: [
                    CircularProgressIndicator(color: AppColors.primary),
                    SizedBox(height: 12),
                    Text(
                      'Processing payment...',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),

      // Pay button
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppNumbers.paddingMedium),
          child: ElevatedButton.icon(
            onPressed: bookingProvider.isProcessing
                ? null
                : () => _pay(bookingProvider),
            icon: const Icon(Icons.verified_outlined),
            label: Text(
              '${AppStrings.payNow} · ${Formatters.currency(bookingProvider.totalAmount)}',
            ),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(double.infinity, 52),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _pay(BookingProvider bookingProvider) async {
    final booking = await bookingProvider.confirmPayment(_method);
    if (!mounted) return;
    if (booking != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppStrings.bookingConfirmed)),
      );
      Navigator.of(context).pushReplacementNamed(
        AppRoutes.confirmation,
        arguments: booking.id,
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Payment could not be processed.')),
      );
    }
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;

  const _SectionLabel(this.label);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppNumbers.paddingMedium,
        AppNumbers.paddingMedium,
        AppNumbers.paddingMedium,
        AppNumbers.paddingSmall,
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;

  const _SummaryRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 14,
          ),
        ),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
        ),
      ],
    );
  }
}