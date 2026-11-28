import 'package:flutter/material.dart';

import '../../models/recycling_bus.dart';
import '../../services/app_scope.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/cards/bus_card.dart';
import '../../widgets/common/animations.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/page_layout.dart';
import '../../widgets/common/section_header.dart';
import '../../widgets/common/simple_bar_chart.dart';

/// Shows every recycling collection bus, its driver, area, status and
/// the next pickup. All data is local sample data.
class BusTrackerScreen extends StatefulWidget {
  const BusTrackerScreen({super.key});

  @override
  State<BusTrackerScreen> createState() => _BusTrackerScreenState();
}

class _BusTrackerScreenState extends State<BusTrackerScreen> {
  BusStatus? _filter;

  @override
  Widget build(BuildContext context) {
    final data = AppScope.watch(context);
    final buses = _filter == null
        ? data.buses
        : data.buses.where((b) => b.status == _filter).toList();
    final onDuty = data.buses
        .where((b) => b.status != BusStatus.maintenance)
        .length;

    return Scaffold(
      appBar: AppBar(title: const Text('Recycling Bus Tracker')),
      body: SafeArea(
        child: PageLayout(
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Collection fleet',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const LivePulse(color: AppTheme.lightGreen, size: 9),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Live (sample) status of the recycling buses of '
                            'your city.',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppTheme.textGrey,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: StatTile(
                            value: '${data.buses.length}',
                            label: 'Total buses',
                            icon: Icons.local_shipping_outlined,
                            color: AppTheme.primaryGreen,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: StatTile(
                            value: '$onDuty',
                            label: 'On duty',
                            icon: Icons.check_circle_outline,
                            color: AppTheme.infoBlue,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: StatTile(
                            value: Format.percent(
                              data.buses.isEmpty
                                  ? 0
                                  : (onDuty / data.buses.length) * 100,
                            ),
                            label: 'Availability',
                            icon: Icons.speed_outlined,
                            color: AppTheme.warningOrange,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _chip(null, 'All', data.buses.length),
                  for (final status in BusStatus.values)
                    _chip(
                      status,
                      status.label,
                      data.buses.where((b) => b.status == status).length,
                    ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const SectionHeader(title: 'Buses'),
            const SizedBox(height: 12),
            if (buses.isEmpty)
              const Card(
                child: EmptyState(
                  icon: Icons.no_transfer_outlined,
                  title: 'No buses found',
                  message: 'No recycling bus matches this status right now.',
                ),
              )
            else
              StaggeredList(
                children: [for (final bus in buses) BusCard(bus: bus)],
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _chip(BusStatus? status, String label, int count) {
    final isSelected = _filter == status;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text('$label ($count)'),
        selected: isSelected,
        checkmarkColor: Colors.white,
        labelStyle: TextStyle(
          color: isSelected ? Colors.white : AppTheme.primaryGreen,
          fontWeight: FontWeight.w600,
        ),
        side: BorderSide(
          color: isSelected ? AppTheme.primaryGreen : AppTheme.borderGrey,
        ),
        onSelected: (_) => setState(() => _filter = status),
      ),
    );
  }
}
