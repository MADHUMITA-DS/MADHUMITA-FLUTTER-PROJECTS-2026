import 'package:flutter/material.dart';

import '../../models/availability.dart';
import '../../utils/helpers.dart';

class AvailabilityList extends StatelessWidget {
  const AvailabilityList({
    super.key,
    required this.entries,
    this.compact = false,
  });

  final List<AvailabilityEntry> entries;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (entries.isEmpty) {
      return Text(
        'No availability set yet.',
        style: TextStyle(color: scheme.onSurfaceVariant),
      );
    }

    final valid = entries.where((e) => e.isValid).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < valid.length; i++) ...[
          Row(
            children: [
              Container(
                width: 92,
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 10),
                decoration: BoxDecoration(
                  color: scheme.primaryContainer.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  valid[i].day,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: scheme.onPrimaryContainer,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              if (valid[i].isValid)
                Expanded(
                  child: Text(
                    '${Helpers.formatTime(valid[i].startTime)} – '
                    '${Helpers.formatTime(valid[i].endTime)}',
                    style: TextStyle(fontSize: 13.5, color: scheme.onSurfaceVariant),
                  ),
                ),
              if (!compact)
                Text(
                  '${valid[i].hours.toStringAsFixed(1)}h',
                  style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
                ),
            ],
          ),
          if (i != valid.length - 1) const SizedBox(height: 8),
        ],
      ],
    );
  }
}