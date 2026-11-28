import 'package:flutter/material.dart';

import '../../models/waste_record.dart';
import '../../services/app_scope.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/info_row.dart';
import '../../widgets/common/page_layout.dart';
import '../../widgets/common/ring_progress.dart';
import '../../widgets/common/section_header.dart';
import '../../widgets/common/simple_bar_chart.dart';
import '../../widgets/dashboard_stat_card.dart';

/// Reports dashboard. Every number is calculated from the local data.
class AdminReportsScreen extends StatelessWidget {
  const AdminReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final data = AppScope.watch(context);
    final byCategory = data.weightByCategory;
    final total = data.totalWasteCollectedKg;
    final activeUsers = data.normalUsers.where((u) => u.isActive).length;

    return Scaffold(
      appBar: AppBar(title: const Text('Reports')),
      body: SafeArea(
        child: PageLayout(
          children: [
            const SectionHeader(
              title: 'Waste report',
              subtitle: 'Everything collected so far',
            ),
            const SizedBox(height: 12),
            StatGrid(
              children: [
                DashboardStatCard(
                  title: 'Total Waste Collected',
                  value: Format.weight(total),
                  icon: Icons.recycling,
                  color: AppTheme.primaryGreen,
                ),
                for (final category in WasteCategory.values)
                  DashboardStatCard(
                    title: '${category.label} Collected',
                    value: Format.weight(byCategory[category] ?? 0),
                    icon: category.icon,
                    color: category.color,
                  ),
              ],
            ),
            const SizedBox(height: 24),
            const SectionHeader(
              title: 'Waste per category',
              subtitle: 'Weight in kilograms',
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: total == 0
                    ? const EmptyState(
                        icon: Icons.bar_chart_outlined,
                        title: 'No data yet',
                        message: 'Waste records will show up in this chart.',
                      )
                    : Column(
                        children: [
                          SimpleBarChart(
                            height: 200,
                            entries: [
                              for (final entry in byCategory.entries)
                                BarChartEntry(
                                  label: entry.key.label,
                                  value: entry.value,
                                  color: entry.key.color,
                                ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          const Divider(height: 1),
                          const SizedBox(height: 12),
                          for (final entry in byCategory.entries)
                            ProgressBarRow(
                              label: entry.key.label,
                              ratio: total == 0 ? 0 : entry.value / total,
                              color: entry.key.color,
                              trailing: total == 0
                                  ? '0%'
                                  : Format.percent((entry.value / total) * 100),
                            ),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 24),
            const SectionHeader(
              title: 'Users & pickups',
              subtitle: 'Participation of the community',
            ),
            const SizedBox(height: 12),
            StatGrid(
              children: [
                DashboardStatCard(
                  title: 'Total Users',
                  value: '${data.totalUserCount}',
                  subtitle: '$activeUsers active',
                  icon: Icons.groups_outlined,
                  color: AppTheme.infoBlue,
                ),
                DashboardStatCard(
                  title: 'Total Pickup Requests',
                  value: '${data.totalPickupRequestCount}',
                  icon: Icons.assignment_outlined,
                  color: AppTheme.warningOrange,
                ),
                DashboardStatCard(
                  title: 'Completed Pickups',
                  value: '${data.completedPickupCount}',
                  icon: Icons.check_circle_outline,
                  color: AppTheme.primaryGreen,
                ),
                DashboardStatCard(
                  title: 'Pending Requests',
                  value: '${data.pendingRequestCount}',
                  icon: Icons.pending_actions_outlined,
                  color: const Color(0xFF7E57C2),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const SectionHeader(title: 'Overall recycling'),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Center(
                      child: RingProgress(
                        percent: data.overallRecyclingRate,
                        size: 170,
                        label: 'recycled',
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Divider(height: 1),
                    const SizedBox(height: 8),
                    InfoRow(
                      icon: Icons.delete_outline,
                      label: 'Total waste generated',
                      value: Format.weight(
                        data.areas.fold<double>(
                          0,
                          (sum, area) => sum + area.totalWasteGeneratedKg,
                        ),
                      ),
                    ),
                    InfoRow(
                      icon: Icons.recycling,
                      label: 'Total waste recycled',
                      value: Format.weight(
                        data.areas.fold<double>(
                          0,
                          (sum, area) => sum + area.totalWasteRecycledKg,
                        ),
                      ),
                    ),
                    InfoRow(
                      icon: Icons.location_city_outlined,
                      label: 'Areas covered',
                      value: '${data.totalAreaCount}',
                    ),
                    InfoRow(
                      icon: Icons.local_shipping_outlined,
                      label: 'Collection buses',
                      value: '${data.totalBusCount}',
                    ),
                    InfoRow(
                      icon: Icons.workspace_premium_outlined,
                      label: 'Points awarded',
                      value:
                          '${data.wasteRecords.fold<int>(0, (sum, r) => sum + r.pointsEarned)}',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            const SectionHeader(title: 'Area comparison'),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    for (final area in data.areas)
                      ProgressBarRow(
                        label: area.name,
                        ratio: area.recyclingRate / 100,
                        trailing: Format.percent(area.recyclingRate),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
