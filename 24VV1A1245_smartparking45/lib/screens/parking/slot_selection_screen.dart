import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app/routes.dart';
import '../../models/parking_slot.dart';
import '../../providers/parking_provider.dart';
import '../../utils/constants.dart';
import '../../utils/formatters.dart';
import '../../widgets/slot_widget.dart';

class SlotSelectionScreen extends StatefulWidget {
  final String locationId;

  const SlotSelectionScreen({super.key, required this.locationId});

  @override
  State<SlotSelectionScreen> createState() => _SlotSelectionScreenState();
}

class _SlotSelectionScreenState extends State<SlotSelectionScreen> {
  ParkingSlot? _selectedSlot;

  @override
  Widget build(BuildContext context) {
    final parkingProvider = context.watch<ParkingProvider>();
    final location = parkingProvider.getById(widget.locationId);
    final floors = _groupByFloor(location.slots);

    return Scaffold(
      appBar: AppBar(title: const Text('Select Slot')),
      body: Column(
        children: [
          // Parking summary bar
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppNumbers.paddingMedium),
            color: AppColors.primary.withAlpha(10),
            child: Row(
              children: [
                const Icon(Icons.local_parking, color: AppColors.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        location.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${location.availableSlots} ${AppStrings.availableSlots} · '
                        '${Formatters.currency(location.pricePerHour)}${AppStrings.perHour}',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Legend
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppNumbers.paddingMedium,
              vertical: AppNumbers.paddingSmall,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: const [
                _LegendItem(status: SlotStatus.available, label: 'Available'),
                _LegendItem(status: SlotStatus.occupied, label: 'Occupied'),
                _LegendItem(status: SlotStatus.selected, label: 'Selected'),
                _LegendItem(status: SlotStatus.reserved, label: 'Reserved'),
              ],
            ),
          ),

          const Divider(height: 1),

          // Floor scroll area
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(AppNumbers.paddingMedium),
              itemCount: floors.length,
              itemBuilder: (context, index) {
                final floor = floors.entries.elementAt(index);
                return _FloorSection(
                  floorName: floor.key,
                  slots: floor.value,
                  selectedSlot: _selectedSlot,
                  onSlotTap: (slot) {
                    if (slot.status == SlotStatus.available) {
                      setState(() => _selectedSlot = slot);
                    }
                  },
                );
              },
            ),
          ),
        ],
      ),

      // Selected slot summary + continue button
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.all(AppNumbers.paddingMedium),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppNumbers.radiusLarge),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withAlpha(15),
                blurRadius: 12,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: _selectedSlot == null
              ? const Text(
                  'Tap an available slot to select it.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textSecondary),
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.check_circle, color: AppColors.success),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Slot ${_selectedSlot!.number} · ${_selectedSlot!.floor} · ${_selectedSlot!.typeLabel}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        Text(
                          Formatters.currency(location.pricePerHour),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: () => Navigator.of(context).pushNamed(
                          AppRoutes.booking,
                          arguments: {
                            'locationId': widget.locationId,
                            'slotId': _selectedSlot!.id,
                          },
                        ),
                        icon: const Icon(Icons.arrow_forward_rounded),
                        label: const Text(AppStrings.continueBooking),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Map<String, List<ParkingSlot>> _groupByFloor(List<ParkingSlot> slots) {
    final map = <String, List<ParkingSlot>>{};
    for (final slot in slots) {
      map.putIfAbsent(slot.floor, () => []).add(slot);
    }
    return map;
  }
}

class _FloorSection extends StatelessWidget {
  final String floorName;
  final List<ParkingSlot> slots;
  final ParkingSlot? selectedSlot;
  final void Function(ParkingSlot) onSlotTap;

  const _FloorSection({
    required this.floorName,
    required this.slots,
    required this.selectedSlot,
    required this.onSlotTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.layers_outlined,
              size: 18,
              color: AppColors.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              floorName,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: slots.map((slot) {
            final isCurrent = selectedSlot != null && selectedSlot!.number == slot.number;
            return SlotWidget(
              slot: isCurrent ? selectedSlot! : slot,
              onTap: () => onSlotTap(slot),
            );
          }).toList(),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  final SlotStatus status;
  final String label;

  const _LegendItem({required this.status, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: SlotWidget.statusColor(status).withAlpha(30),
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: SlotWidget.statusColor(status)),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ],
    );
  }
}