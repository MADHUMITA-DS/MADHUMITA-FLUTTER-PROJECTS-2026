import 'package:flutter/material.dart';

class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.status});

  final String status;

  static (Color, IconData) _style(String status) {
    switch (status) {
      case 'accepted':
        return (const Color(0xFF16A34A), Icons.check_circle);
      case 'rejected':
        return (const Color(0xFFDC2626), Icons.cancel);
      case 'completed':
        return (const Color(0xFF2563EB), Icons.task_alt);
      case 'cancelled':
        return (const Color(0xFF6B7280), Icons.cancel_outlined);
      default:
        return (const Color(0xFFD97706), Icons.hourglass_top);
    }
  }

  @override
  Widget build(BuildContext context) {
    final (color, icon) = _style(status);
    final label = status[0].toUpperCase() + status.substring(1);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}