import 'package:flutter/material.dart';

import '../../models/waste_record.dart';
import '../../services/app_scope.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/cards/pickup_request_card.dart';
import '../../widgets/cards/waste_record_card.dart';
import '../../widgets/common/animations.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/info_row.dart';
import '../../widgets/common/page_layout.dart';
import '../../widgets/common/section_header.dart';
import '../../widgets/common/simple_bar_chart.dart';

/// Full details of one user: contact info, recycling statistics,
/// waste records and pickup requests.
class AdminUserDetailScreen extends StatelessWidget {
  final String userId;

  const AdminUserDetailScreen({super.key, required this.userId});

  @override
  Widget build(BuildContext context) {
    final data = AppScope.watch(context);
    final users = data.users.where((u) => u.id == userId);
    if (users.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('User details')),
        body: const EmptyState(
          icon: Icons.person_off_outlined,
          title: 'User not found',
          message: 'This user is no longer available.',
        ),
      );
    }

    final user = users.first;
    final records = data.recordsForUser(user.id);
    final requests = data.requestsForUser(user.id);

    return Scaffold(
      appBar: AppBar(title: const Text('User details')),
      body: SafeArea(
        child: PageLayout(
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 32,
                          backgroundColor: AppTheme.softGreen,
                          child: Text(
                            user.initials,
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primaryGreen,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user.fullName,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.textDark,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                user.isActive
                                    ? 'Active user'
                                    : 'Deactivated account',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: user.isActive
                                      ? AppTheme.primaryGreen
                                      : AppTheme.dangerRed,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Divider(height: 1),
                    const SizedBox(height: 12),
                    InfoRow(
                      icon: Icons.email_outlined,
                      label: 'Email',
                      value: user.email,
                    ),
                    InfoRow(
                      icon: Icons.phone_outlined,
                      label: 'Phone',
                      value: user.phone,
                    ),
                    InfoRow(
                      icon: Icons.home_outlined,
                      label: 'Address',
                      value: user.address,
                    ),
                    InfoRow(
                      icon: Icons.location_on_outlined,
                      label: 'Area',
                      value: user.area,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: StatTile(
                    value: Format.weight(user.totalWasteKg),
                    label: 'Total recycled',
                    icon: Icons.scale_outlined,
                    color: AppTheme.primaryGreen,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: StatTile(
                    value: '${user.points}',
                    label: 'Points',
                    icon: Icons.stars_outlined,
                    color: AppTheme.warningOrange,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: StatTile(
                    value: '${requests.length}',
                    label: 'Pickups',
                    icon: Icons.local_shipping_outlined,
                    color: AppTheme.infoBlue,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            const SectionHeader(title: 'Waste records'),
            const SizedBox(height: 12),
            if (records.isEmpty)
              const Card(
                child: EmptyState(
                  icon: Icons.inbox_outlined,
                  title: 'No waste records',
                  message: 'This user has not added any waste yet.',
                ),
              )
            else ...[
              SimpleBarChart(
                height: 160,
                entries: [
                  for (final category in records.map((r) => r.category).toSet())
                    BarChartEntry(
                      label: category.label,
                      value: records
                          .where((r) => r.category == category)
                          .fold(0.0, (sum, r) => sum + r.weightKg),
                      color: category.color,
                    ),
                ],
              ),
              const SizedBox(height: 14),
              StaggeredList(
                children: [
                  for (final record in records.take(3))
                    WasteRecordCard(record: record),
                ],
              ),
            ],
            const SizedBox(height: 22),
            const SectionHeader(title: 'Pickup requests'),
            const SizedBox(height: 12),
            if (requests.isEmpty)
              const Card(
                child: EmptyState(
                  icon: Icons.local_shipping_outlined,
                  title: 'No pickup requests',
                  message: 'This user has not requested a pickup yet.',
                ),
              )
            else
              StaggeredList(
                children: [
                  for (final request in requests)
                    PickupRequestCard(request: request),
                ],
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
