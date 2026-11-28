import 'package:flutter/material.dart';
import '../../models/item.dart';
import '../../utils/constants.dart';

class StatusBadge extends StatelessWidget {
  final ItemStatus status;

  const StatusBadge({super.key, required this.status});

  Color _color() {
    switch (status) {
      case ItemStatus.lost:
        return AppColors.lost;
      case ItemStatus.found:
        return AppColors.found;
      case ItemStatus.recovered:
        return AppColors.recovered;
    }
  }

  String _text() {
    switch (status) {
      case ItemStatus.lost:
        return 'Lost';
      case ItemStatus.found:
        return 'Found';
      case ItemStatus.recovered:
        return 'Recovered';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: _color(),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        _text(),
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
