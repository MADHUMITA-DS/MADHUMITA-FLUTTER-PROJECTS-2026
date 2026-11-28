import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app/routes.dart';
import '../../models/vehicle.dart';
import '../../providers/auth_provider.dart';
import '../../providers/booking_provider.dart';
import '../../providers/parking_provider.dart';
import '../../utils/constants.dart';
import '../../utils/formatters.dart';

class BookingFormScreen extends StatefulWidget {
  final String locationId;
  final String slotId;

  const BookingFormScreen({
    super.key,
    required this.locationId,
    required this.slotId,
  });

  @override
  State<BookingFormScreen> createState() => _BookingFormScreenState();
}

class _BookingFormScreenState extends State<BookingFormScreen> {
  DateTime _date = DateTime.now();
  late DateTime _startTime = DateTime(
    _date.year,
    _date.month,
    _date.day,
    DateTime.now().hour + 1,
  );
  int _durationHours = 1;
  String? _vehicleId;

  static const List<int> _durations = [1, 2, 3, 4, 6, 8, 12, 24];

  @override
  Widget build(BuildContext context) {
    final parkingProvider = context.watch<ParkingProvider>();
    final bookingProvider = context.watch<BookingProvider>();
    final authProvider = context.watch<AuthProvider>();
    final location = parkingProvider.getById(widget.locationId);
    final vehicles = authProvider.user?.vehicles ?? const <Vehicle>[];

    if (_vehicleId == null && vehicles.isNotEmpty) {
      _vehicleId = vehicles.first.id;
    }

    final parkingFee = location.pricePerHour * _durationHours;
    final serviceFee = (parkingFee * 0.05).roundToDouble();
    final total = parkingFee + serviceFee;

    return Scaffold(
      appBar: AppBar(title: const Text('Book Parking')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: AppNumbers.paddingLarge),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Parking + slot summary
            Padding(
              padding: const EdgeInsets.all(AppNumbers.paddingMedium),
              child: Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(AppNumbers.paddingMedium),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        location.name,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Slot ${widget.slotId.split('s').last} · '
                        '${Formatters.currency(location.pricePerHour)}/hour',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Vehicle
            _SectionLabel('Select your vehicle'),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppNumbers.paddingMedium,
              ),
              child: Wrap(
                spacing: 10,
                runSpacing: 10,
                children: vehicles.map((v) {
                  return ChoiceChip(
                    avatar: Icon(
                      Icons.directions_car_outlined,
                      size: 18,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    label: Text(v.displayName),
                    selected: _vehicleId == v.id,
                    selectedColor: Theme.of(context).colorScheme.primaryContainer,
                    labelStyle: TextStyle(
                      color: _vehicleId == v.id
                          ? Theme.of(context).colorScheme.onPrimaryContainer
                          : Theme.of(context).colorScheme.onSurface,
                      fontWeight: _vehicleId == v.id
                          ? FontWeight.w600
                          : FontWeight.normal,
                    ),
                    onSelected: (_) => setState(() => _vehicleId = v.id),
                  );
                }).toList(),
              ),
            ),

            // Date + time
            _SectionLabel('Schedule'),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppNumbers.paddingMedium,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _PickerTile(
                      icon: Icons.calendar_today_outlined,
                      label: Formatters.date(_date),
                      onTap: _pickDate,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _PickerTile(
                      icon: Icons.schedule,
                      label: Formatters.time(_startTime),
                      onTap: _pickTime,
                    ),
                  ),
                ],
              ),
            ),

            // Duration
            _SectionLabel('Duration'),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppNumbers.paddingMedium,
              ),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _durations.map((h) {
                  final selected = _durationHours == h;
                  return ChoiceChip(
                    label: Text(h < 24 ? '$h hr' : '24 hr'),
                    selected: selected,
                    selectedColor: Theme.of(context).colorScheme.primary,
                    labelStyle: TextStyle(
                      color: selected
                          ? Theme.of(context).colorScheme.onPrimary
                          : Theme.of(context).colorScheme.onSurface,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                    ),
                    checkmarkColor: Theme.of(context).colorScheme.onPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        AppNumbers.radiusSmall,
                      ),
                    ),
                    onSelected: (_) => setState(() => _durationHours = h),
                  );
                }).toList(),
              ),
            ),

            // Price breakdown
            const SizedBox(height: 24),
            _SectionLabel(AppStrings.bookingSummary),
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
                        label: 'Parking fee (${_durationHours}h)',
                        value: Formatters.currency(parkingFee),
                      ),
                      const SizedBox(height: 8),
                      _SummaryRow(
                        label: 'Service fee',
                        value: Formatters.currency(serviceFee),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Divider(height: 1),
                      ),
                      _SummaryRow(
                        label: AppStrings.totalAmount,
                        value: Formatters.currency(total),
                        bold: true,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppNumbers.paddingMedium),
          child: ElevatedButton.icon(
            onPressed: _vehicleId == null
                ? null
                : () {
                    bookingProvider.startDraft(
                      locationId: widget.locationId,
                      slotId: widget.slotId,
                      vehicleId: _vehicleId!,
                      date: _date,
                      startTime: _startTime,
                      durationHours: _durationHours,
                    );
                    Navigator.of(context).pushNamed(AppRoutes.payment);
                  },
            icon: const Icon(Icons.payment),
            label: Text(AppStrings.proceedToPayment),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(double.infinity, 52),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: now,
      lastDate: now.add(const Duration(days: 30)),
    );
    if (picked != null) {
      setState(() {
        _date = picked;
        _startTime = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _startTime.hour,
          _startTime.minute,
        );
      });
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_startTime),
    );
    if (picked != null) {
      setState(() {
        _startTime = DateTime(
          _date.year,
          _date.month,
          _date.day,
          picked.hour,
          picked.minute,
        );
      });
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

class _PickerTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _PickerTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppNumbers.radiusMedium),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppNumbers.paddingMedium,
          vertical: AppNumbers.paddingMedium,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppNumbers.radiusMedium),
          border: Border.all(color: AppColors.divider),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: AppColors.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;

  const _SummaryRow({
    required this.label,
    required this.value,
    this.bold = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            color: bold
                ? Theme.of(context).colorScheme.onSurface
                : AppColors.textSecondary,
            fontSize: bold ? 15 : 14,
            fontWeight: bold ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: bold
                ? Theme.of(context).colorScheme.primary
                : Theme.of(context).colorScheme.onSurface,
            fontSize: bold ? 16 : 14,
            fontWeight: bold ? FontWeight.bold : FontWeight.w600,
          ),
        ),
      ],
    );
  }
}