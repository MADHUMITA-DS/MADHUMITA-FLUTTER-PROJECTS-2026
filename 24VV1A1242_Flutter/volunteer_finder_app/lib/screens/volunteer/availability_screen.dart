import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/availability.dart';
import '../../state/app_state.dart';
import '../../utils/constants.dart';
import '../../widgets/common/availability_list.dart';
import '../../widgets/common/empty_state.dart';

class AvailabilityScreen extends StatefulWidget {
  const AvailabilityScreen({super.key});

  @override
  State<AvailabilityScreen> createState() => _AvailabilityScreenState();
}

class _AvailabilityScreenState extends State<AvailabilityScreen> {
  bool _saving = false;

  Future<void> _addEntry(String volunteerId) async {
    final scheme = Theme.of(context).colorScheme;
    String? selectedDay;
    TimeOfDay start = const TimeOfDay(hour: 9, minute: 0);
    TimeOfDay end = const TimeOfDay(hour: 17, minute: 0);

    await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('Add Availability'),
            content: SizedBox(
              width: 320,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: selectedDay,
                    hint: const Text('Select day'),
                    items: [
                      for (final day in AppConstants.days)
                        DropdownMenuItem(value: day, child: Text(day)),
                    ],
                    onChanged: (value) =>
                        setDialogState(() => selectedDay = value),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final picked = await showTimePicker(
                              context: context,
                              initialTime: start,
                            );
                            if (picked != null) {
                              setDialogState(() => start = picked);
                            }
                          },
                          icon: const Icon(Icons.schedule, size: 18),
                          label: Text('Start ${_fmt(start)}'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final picked = await showTimePicker(
                              context: context,
                              initialTime: end,
                            );
                            if (picked != null) {
                              setDialogState(() => end = picked);
                            }
                          },
                          icon: const Icon(Icons.schedule, size: 18),
                          label: Text('End ${_fmt(end)}'),
                        ),
                      ),
                    ],
                  ),
                  if (selectedDay == null)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(
                        'Please select a day.',
                        style: TextStyle(color: scheme.error, fontSize: 12.5),
                      ),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () async {
                  if (selectedDay == null) return;
                  final entry = AvailabilityEntry(
                    volunteerId: volunteerId,
                    day: selectedDay!,
                    startTime: start,
                    endTime: end,
                  );
                  if (!entry.isValid) {
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        const SnackBar(
                          content: Text('End time must be after start time.'),
                        ),
                      );
                    return;
                  }
                  Navigator.of(context).pop(true);
                  setState(() => _saving = true);
                  await context
                      .read<AppState>()
                      .volunteers
                      .addAvailabilityEntry(entry);
                  if (mounted) setState(() => _saving = false);
                },
                child: const Text('Add'),
              ),
            ],
          );
        },
      ),
    );
  }

  String _fmt(TimeOfDay t) {
    final hour = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final minute = t.minute.toString().padLeft(2, '0');
    final period = t.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $period';
  }

  Future<void> _deleteEntry(String volunteerId, String day) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove availability?'),
        content: Text('Remove your availability on $day?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    if (!mounted) return;
    setState(() => _saving = true);
    await context
        .read<AppState>()
        .volunteers
        .removeAvailabilityEntry(volunteerId, day);
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final user = state.currentUser;
    if (user == null) return const SizedBox.shrink();

    final entries = state.availabilityFor(user.uid);
    final hours = state.totalAvailabilityHours(user.uid);

    return Scaffold(
      appBar: AppBar(title: const Text('My Availability')),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Weekly availability',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Volunteers with availability set are shown as available to people who need help.',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 12),
                      AvailabilityList(entries: entries),
                      const SizedBox(height: 10),
                      Text(
                        entries.isEmpty
                            ? 'No availability set. Add your first slot below.'
                            : 'Total: $hours hrs per week',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (entries.isEmpty)
                const Card(
                  child: EmptyState(
                    icon: Icons.event_busy,
                    title: 'No Availability Set',
                    message:
                        'Add your available days and times so people can request your help.',
                  ),
                ),
              const SizedBox(height: 12),
              for (final entry in entries)
                if (entry.isValid)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 6),
                        child: Row(
                          children: [
                            const Icon(Icons.event_available_outlined),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                '${entry.day} · ${_fmt(entry.startTime)} – ${_fmt(entry.endTime)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Remove',
                              onPressed: () =>
                                  _deleteEntry(user.uid, entry.day),
                              icon: const Icon(Icons.delete_outline),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              const SizedBox(height: 8),
            ],
          ),
          if (_saving)
            Positioned.fill(
              child: ColoredBox(
                color: Colors.black.withValues(alpha: 0.1),
                child: const Center(
                  child: CircularProgressIndicator(),
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addEntry(user.uid),
        icon: const Icon(Icons.add),
        label: const Text('Add Slot'),
      ),
    );
  }
}