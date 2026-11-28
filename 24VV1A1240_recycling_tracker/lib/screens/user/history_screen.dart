import 'package:flutter/material.dart';

import '../../models/waste_record.dart';
import '../../services/app_scope.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/cards/waste_record_card.dart';
import '../../widgets/common/animations.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/page_layout.dart';
import '../../widgets/common/simple_bar_chart.dart';

/// "History" tab - every waste record added by the user, with a filter
/// for the waste category.
class HistoryScreen extends StatefulWidget {
  /// Switches the shell to the "Add Waste" tab.
  final VoidCallback onAddWaste;

  const HistoryScreen({super.key, required this.onAddWaste});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  WasteCategory? _category;

  @override
  Widget build(BuildContext context) {
    final data = AppScope.watch(context);
    final user = data.activeUser;
    final allRecords = data.recordsForUser(user.id);
    final records = _category == null
        ? allRecords
        : allRecords.where((r) => r.category == _category).toList();

    final totalPoints = allRecords.fold<int>(
      0,
      (sum, record) => sum + record.pointsEarned,
    );
    final categoryTotals = <WasteCategory, double>{};
    for (final record in allRecords) {
      categoryTotals[record.category] =
          (categoryTotals[record.category] ?? 0) + record.weightKg;
    }

    return SafeArea(
      child: PageLayout(
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Waste history',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Everything you have recycled so far in this session.',
                    style: TextStyle(fontSize: 13, color: AppTheme.textGrey),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: StatTile(
                          value: '${allRecords.length}',
                          label: 'Records',
                          icon: Icons.list_alt_outlined,
                          color: AppTheme.infoBlue,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: StatTile(
                          value: Format.weight(user.totalWasteKg),
                          label: 'Recycled',
                          icon: Icons.scale_outlined,
                          color: AppTheme.primaryGreen,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: StatTile(
                          value: '$totalPoints',
                          label: 'Points',
                          icon: Icons.stars_outlined,
                          color: AppTheme.warningOrange,
                        ),
                      ),
                    ],
                  ),
                  if (categoryTotals.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    const Text(
                      'Weight per category',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SimpleBarChart(
                      height: 150,
                      entries: [
                        for (final entry in categoryTotals.entries)
                          BarChartEntry(
                            label: entry.key.label,
                            value: entry.value,
                            color: entry.key.color,
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _chip(null, 'All'),
                for (final category in WasteCategory.values)
                  _chip(category, category.label),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (records.isEmpty)
            Card(
              child: EmptyState(
                icon: Icons.history,
                title: 'No records found',
                message: _category == null
                    ? 'You have not added any waste yet. Start recycling to '
                          'earn points.'
                    : 'No ${_category!.label.toLowerCase()} records yet.',
                actionLabel: 'Add Waste',
                onAction: widget.onAddWaste,
              ),
            )
          else
            StaggeredList(
              children: [
                for (final record in records) WasteRecordCard(record: record),
              ],
            ),
        ],
      ),
    );
  }

  Widget _chip(WasteCategory? category, String label) {
    final isSelected = _category == category;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        selected: isSelected,
        checkmarkColor: Colors.white,
        labelStyle: TextStyle(
          color: isSelected ? Colors.white : AppTheme.primaryGreen,
          fontWeight: FontWeight.w600,
        ),
        side: BorderSide(
          color: isSelected ? AppTheme.primaryGreen : AppTheme.borderGrey,
        ),
        onSelected: (_) => setState(() => _category = category),
      ),
    );
  }
}
