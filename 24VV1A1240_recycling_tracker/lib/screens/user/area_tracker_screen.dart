import 'package:flutter/material.dart';

import '../../models/recycling_area.dart';
import '../../services/app_scope.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/common/animations.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/page_layout.dart';
import '../../widgets/common/ring_progress.dart';
import '../../widgets/common/section_header.dart';
import '../../widgets/common/simple_bar_chart.dart';
import '../../widgets/dashboard_stat_card.dart';

/// Recycling statistics of one area. By default it shows the area of the
/// logged in user; the admin can look at any area from the dropdown.
class AreaTrackerScreen extends StatefulWidget {
  const AreaTrackerScreen({super.key});

  @override
  State<AreaTrackerScreen> createState() => _AreaTrackerScreenState();
}

class _AreaTrackerScreenState extends State<AreaTrackerScreen> {
  String? _selectedArea;

  @override
  Widget build(BuildContext context) {
    final data = AppScope.watch(context);
    final userAreaName = data.activeUser.area;
    final areaName = _selectedArea ?? userAreaName;
    final area = data.areaByName(areaName);

    return Scaffold(
      appBar: AppBar(title: const Text('Area Recycling Tracker')),
      body: SafeArea(
        child: area == null
            ? EmptyState(
                icon: Icons.location_off_outlined,
                title: 'Area not found',
                message: 'No recycling data is available for "$areaName" yet.',
                actionLabel: 'Go back',
                onAction: () => Navigator.of(context).pop(),
              )
            : PageLayout(
                children: [
                  _AreaSelector(
                    areas: data.areaNames,
                    selected: areaName,
                    onChanged: (value) => setState(() => _selectedArea = value),
                  ),
                  const SizedBox(height: 18),
                  FadeSlideIn(
                    // New key => the card re-enters when another area is picked.
                    key: ValueKey('hero-$areaName'),
                    child: _HeroCard(area: area),
                  ),
                  const SizedBox(height: 18),
                  const SectionHeader(title: 'Area statistics'),
                  const SizedBox(height: 12),
                  StatGrid(
                    maxItemWidth: 165,
                    itemExtent: 124,
                    children: [
                      DashboardStatTile(
                        label: 'Population',
                        value: Format.number(area.population),
                        icon: Icons.groups_outlined,
                        color: AppTheme.infoBlue,
                      ),
                      DashboardStatTile(
                        label: 'Households',
                        value: Format.number(area.households),
                        icon: Icons.home_work_outlined,
                        color: AppTheme.lightGreen,
                      ),
                      DashboardStatTile(
                        label: 'Active users',
                        value: Format.number(area.activeUsers),
                        icon: Icons.person_outline,
                        color: AppTheme.warningOrange,
                      ),
                      DashboardStatTile(
                        label: 'People / household',
                        value: area.peoplePerHousehold.toStringAsFixed(1),
                        icon: Icons.family_restroom_outlined,
                        color: AppTheme.primaryGreen,
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  const SectionHeader(title: 'Waste performance'),
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          ProgressBarRow(
                            label: 'Total waste generated',
                            ratio: 1,
                            trailing: Format.weight(area.totalWasteGeneratedKg),
                            color: AppTheme.infoBlue,
                          ),
                          ProgressBarRow(
                            label: 'Total waste recycled',
                            ratio: area.recyclingRate / 100,
                            trailing: Format.percent(area.recyclingRate),
                          ),
                          ProgressBarRow(
                            label: 'Sent to landfill',
                            ratio: area.recyclingRate > 0
                                ? (area.nonRecycledKg /
                                      area.totalWasteGeneratedKg)
                                : 0,
                            trailing: area.totalWasteGeneratedKg > 0
                                ? Format.percent(100 - area.recyclingRate)
                                : '0%',
                            color: AppTheme.dangerRed,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  const SectionHeader(
                    title: 'How this area is doing',
                    subtitle: 'Quick comparison with the city average',
                  ),
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          ProgressBarRow(
                            label: 'This area',
                            ratio: area.recyclingRate / 100,
                            trailing: Format.percent(area.recyclingRate),
                          ),
                          ProgressBarRow(
                            label: 'City average',
                            ratio: data.overallRecyclingRate / 100,
                            trailing: Format.percent(data.overallRecyclingRate),
                            color: AppTheme.infoBlue,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  const SectionHeader(title: 'All areas'),
                  const SizedBox(height: 12),
                  SimpleBarChart(
                    height: 190,
                    entries: [
                      for (final item in data.areas)
                        BarChartEntry(
                          label: item.name,
                          value: item.recyclingRate,
                          color: AppTheme.primaryGreen,
                        ),
                    ],
                    valueSuffix: '%',
                  ),
                ],
              ),
      ),
    );
  }
}

class _AreaSelector extends StatelessWidget {
  final List<String> areas;
  final String selected;
  final ValueChanged<String> onChanged;

  const _AreaSelector({
    required this.areas,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: areas.contains(selected) ? selected : null,
      decoration: const InputDecoration(
        labelText: 'Select area',
        prefixIcon: Icon(Icons.location_on_outlined),
      ),
      items: [
        for (final name in areas)
          DropdownMenuItem(value: name, child: Text(name)),
      ],
      onChanged: (value) {
        if (value != null) onChanged(value);
      },
    );
  }
}

class _HeroCard extends StatelessWidget {
  final RecyclingArea area;

  const _HeroCard({required this.area});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTheme.radius),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.primaryGreen, AppTheme.darkGreen],
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Recycling rate',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 6),
                Text(
                  area.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  '${Format.weight(area.totalWasteRecycledKg)} recycled out of '
                  '${Format.weight(area.totalWasteGeneratedKg)} generated.',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          RingProgress(
            percent: area.recyclingRate,
            size: 96,
            label: 'recycled',
            color: Colors.white,
          ),
        ],
      ),
    );
  }
}
