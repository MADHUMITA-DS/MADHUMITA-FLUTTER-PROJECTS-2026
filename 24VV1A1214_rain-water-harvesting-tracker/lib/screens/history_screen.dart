import 'package:flutter/material.dart';
import '../models/calculation_record.dart';
import '../services/calculator_service.dart';
import '../services/history_service.dart';

class HistoryScreen extends StatelessWidget {
  final VoidCallback onNavigateToCalculator;

  const HistoryScreen({super.key, required this.onNavigateToCalculator});

  void _showRecordDetails(BuildContext context, CalculationRecord record) {
    final gallons = CalculatorService.litresToGallons(
      record.waterHarvestedLitres,
    );
    final savings = CalculatorService.estimateCostSavings(
      record.waterHarvestedLitres,
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      record.label ?? record.roofType.name,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Calculated on ${record.timestamp.toLocal().toString().split('.')[0]}',
                style: const TextStyle(color: Colors.grey, fontSize: 12),
              ),
              const Divider(height: 24),
              _DetailRow(
                label: 'Roof Material',
                value: record.roofType.name,
                icon: record.roofType.icon,
              ),
              _DetailRow(
                label: 'Runoff Efficiency',
                value: '${(record.runoffCoefficient * 100).toInt()}%',
                icon: Icons.percent,
              ),
              _DetailRow(
                label: 'Catchment Area',
                value: '${record.roofAreaSqm.toStringAsFixed(1)} m²',
                icon: Icons.square_foot,
              ),
              _DetailRow(
                label: 'Rainfall Event',
                value: '${record.rainfallMm.toStringAsFixed(1)} mm',
                icon: Icons.cloud,
              ),
              const Divider(height: 24),
              _DetailRow(
                label: 'Harvested Potential',
                value:
                    '${record.waterHarvestedLitres.toStringAsFixed(1)} L (${gallons.toStringAsFixed(1)} gal)',
                icon: Icons.water_drop,
                isHighlighted: true,
              ),
              _DetailRow(
                label: 'Recommended Tank',
                value:
                    '${record.recommendedTankLitres.toStringAsFixed(0)} Liters',
                icon: Icons.storage,
              ),
              _DetailRow(
                label: 'Estimated Value',
                value: '\$${savings.toStringAsFixed(2)}',
                icon: Icons.savings,
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    side: const BorderSide(color: Colors.red),
                  ),
                  onPressed: () {
                    HistoryService.instance.deleteRecord(record.id);
                    Navigator.pop(context);
                  },
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Delete Calculation'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _confirmClearAll(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear Calculation History?'),
        content: const Text(
          'Are you sure you want to delete all saved calculations? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              HistoryService.instance.clearAll();
              Navigator.pop(ctx);
            },
            child: const Text('Clear All'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final historyService = HistoryService.instance;

    return ListenableBuilder(
      listenable: historyService,
      builder: (context, _) {
        final records = historyService.records;
        final totalHarvest = historyService.totalWaterHarvestedLitres;
        final avgHarvest = historyService.averageHarvestLitres;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Calculation History'),
            actions: [
              if (records.isNotEmpty)
                IconButton(
                  icon: const Icon(Icons.delete_sweep_outlined),
                  tooltip: 'Clear All History',
                  onPressed: () => _confirmClearAll(context),
                ),
            ],
          ),
          body: records.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary.withValues(
                              alpha: 0.1,
                            ),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.history,
                            size: 64,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        const SizedBox(height: 20),
                        const Text(
                          'No Calculations Saved Yet',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Perform a calculation and tap "Save to History" to keep track of your rainwater harvest sites.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey),
                        ),
                        const SizedBox(height: 24),
                        FilledButton.icon(
                          onPressed: onNavigateToCalculator,
                          icon: const Icon(Icons.calculate),
                          label: const Text('Go to Calculator'),
                        ),
                      ],
                    ),
                  ),
                )
              : CustomScrollView(
                  slivers: [
                    // Summary Header Card
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest
                                .withValues(alpha: 0.4),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: theme.colorScheme.outlineVariant
                                  .withValues(alpha: 0.5),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _SummaryItem(
                                label: 'Total Tracked',
                                value:
                                    '${(totalHarvest / 1000).toStringAsFixed(1)} kL',
                                icon: Icons.water,
                                color: Colors.blue,
                              ),
                              Container(
                                width: 1,
                                height: 40,
                                color: theme.colorScheme.outlineVariant,
                              ),
                              _SummaryItem(
                                label: 'Average Yield',
                                value: '${avgHarvest.toStringAsFixed(0)} L',
                                icon: Icons.analytics_outlined,
                                color: Colors.teal,
                              ),
                              Container(
                                width: 1,
                                height: 40,
                                color: theme.colorScheme.outlineVariant,
                              ),
                              _SummaryItem(
                                label: 'Calculations',
                                value: '${records.length}',
                                icon: Icons.format_list_numbered,
                                color: Colors.indigo,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // Records List
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate((context, index) {
                          final record = records[index];
                          final dateStr =
                              '${record.timestamp.day}/${record.timestamp.month}/${record.timestamp.year}';

                          return Dismissible(
                            key: Key(record.id),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 20),
                              decoration: BoxDecoration(
                                color: Colors.red.shade400,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(
                                Icons.delete,
                                color: Colors.white,
                              ),
                            ),
                            onDismissed: (_) {
                              historyService.deleteRecord(record.id);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: const Text('Calculation removed'),
                                  action: SnackBarAction(
                                    label: 'Undo',
                                    onPressed: () =>
                                        historyService.addRecord(record),
                                  ),
                                ),
                              );
                            },
                            child: Card(
                              margin: const EdgeInsets.only(bottom: 10),
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                                side: BorderSide(
                                  color: theme.colorScheme.outlineVariant
                                      .withValues(alpha: 0.6),
                                ),
                              ),
                              child: ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 6,
                                ),
                                leading: CircleAvatar(
                                  backgroundColor: Colors.blue.withValues(
                                    alpha: 0.12,
                                  ),
                                  child: Icon(
                                    record.roofType.icon,
                                    color: Colors.blue,
                                  ),
                                ),
                                title: Text(
                                  record.label ?? record.roofType.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(height: 2),
                                    Text(
                                      '${record.roofAreaSqm.toStringAsFixed(0)} m² • ${record.rainfallMm.toStringAsFixed(0)} mm • ${(record.runoffCoefficient * 100).toInt()}% eff.',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color:
                                            theme.colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                    Text(
                                      dateStr,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: Colors.grey,
                                      ),
                                    ),
                                  ],
                                ),
                                trailing: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      '${record.waterHarvestedLitres.toStringAsFixed(0)} L',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                        color: Colors.blue,
                                      ),
                                    ),
                                    Text(
                                      'Tank: ${record.recommendedTankLitres.toStringAsFixed(0)}L',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: Colors.grey,
                                      ),
                                    ),
                                  ],
                                ),
                                onTap: () =>
                                    _showRecordDetails(context, record),
                              ),
                            ),
                          );
                        }, childCount: records.length),
                      ),
                    ),
                    const SliverToBoxAdapter(child: SizedBox(height: 20)),
                  ],
                ),
        );
      },
    );
  }
}

class _SummaryItem extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _SummaryItem({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 11)),
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final bool isHighlighted;

  const _DetailRow({
    required this.label,
    required this.value,
    required this.icon,
    this.isHighlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        children: [
          Icon(
            icon,
            size: 18,
            color: isHighlighted ? Colors.blue : Colors.grey,
          ),
          const SizedBox(width: 10),
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: isHighlighted ? Colors.black87 : Colors.grey.shade700,
              fontWeight: isHighlighted ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
          const Spacer(),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: isHighlighted ? Colors.blue : null,
            ),
          ),
        ],
      ),
    );
  }
}
