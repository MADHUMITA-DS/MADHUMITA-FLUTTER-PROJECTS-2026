import 'package:flutter/material.dart';
import '../models/parking_slot.dart';
import '../utils/constants.dart';

class SlotWidget extends StatelessWidget {
  final ParkingSlot slot;
  final VoidCallback? onTap;

  const SlotWidget({super.key, required this.slot, this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = _statusColor(slot.status);
    final isSelected = slot.status == SlotStatus.selected;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppNumbers.radiusSmall),
      child: Container(
        width: 62,
        height: 62,
        decoration: BoxDecoration(
          color: isSelected
              ? color
              : color.withAlpha(slot.status == SlotStatus.available ? 12 : 30),
          borderRadius: BorderRadius.circular(AppNumbers.radiusSmall),
          border: Border.all(
            color: color,
            width: isSelected ? 2 : 1.2,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              _slotIcon(slot),
              size: 18,
              color: isSelected ? Colors.white : color,
            ),
            const SizedBox(height: 2),
            Text(
              '${slot.number}',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: isSelected ? Colors.white : color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Color statusColor(SlotStatus status) => _statusColor(status);

  static Color _statusColor(SlotStatus status) {
    switch (status) {
      case SlotStatus.available:
        return AppColors.available;
      case SlotStatus.occupied:
        return AppColors.occupied;
      case SlotStatus.reserved:
        return AppColors.reserved;
      case SlotStatus.selected:
        return AppColors.selected;
    }
  }

  static IconData _slotIcon(ParkingSlot slot) {
    switch (slot.type) {
      case SlotType.car:
        return Icons.directions_car_filled_outlined;
      case SlotType.bike:
        return Icons.two_wheeler_outlined;
      case SlotType.ev:
        return Icons.ev_station_outlined;
      case SlotType.disabled:
        return Icons.accessible_outlined;
    }
  }
}