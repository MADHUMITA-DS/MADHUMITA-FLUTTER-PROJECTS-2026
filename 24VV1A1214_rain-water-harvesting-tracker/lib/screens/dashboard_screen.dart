import 'package:flutter/material.dart';
import '../services/calculator_service.dart';
import '../services/history_service.dart';
import '../widgets/stat_card.dart';

class DashboardScreen extends StatelessWidget {
  final VoidCallback onNavigateToCalculator;
  final VoidCallback onNavigateToHistory;
  final VoidCallback onNavigateToUsage;

  const DashboardScreen({
    super.key,
    required this.onNavigateToCalculator,
    required this.onNavigateToHistory,
    required this.onNavigateToUsage,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final historyService = HistoryService.instance;

    return ListenableBuilder(
      listenable: historyService,
      builder: (context, _) {
        final totalHarvest = historyService.totalWaterHarvestedLitres;
        final totalCalculations = historyService.totalCalculations;
        final estimatedSavings = CalculatorService.estimateCostSavings(
          totalHarvest,
        );
        final recentRecords = historyService.records.take(2).toList();

        return Scaffold(
          appBar: AppBar(
            title: const Row(
              children: [
                Icon(Icons.water_drop, color: Colors.blue),
                SizedBox(width: 8),
                Text(
                  'Rain Water Tracker',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            elevation: 0,
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 12.0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Hero Banner
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        theme.colorScheme.primary,
                        theme.colorScheme.tertiary,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: theme.colorScheme.primary.withValues(
                          alpha: 0.25,
                        ),
                        blurRadius: 12,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              '💧 Sustainable Living',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.eco,
                            color: Colors.white70,
                            size: 24,
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Harvest Every Drop',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Accurately calculate runoff potential, size your storage tanks, and conserve municipal water.',
                        style: TextStyle(color: Colors.white70, fontSize: 13),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: theme.colorScheme.primary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: onNavigateToCalculator,
                        icon: const Icon(Icons.calculate, size: 18),
                        label: const Text(
                          'Start Calculator',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // Statistics Section
                Text(
                  'Overview & Impact',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: StatCard(
                        title: 'Total Potential',
                        value: '${totalHarvest.toStringAsFixed(0)} L',
                        subtitle:
                            '${(totalHarvest / 1000).toStringAsFixed(1)} kL tracked',
                        icon: Icons.water,
                        color: Colors.blue,
                        onTap: onNavigateToHistory,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: StatCard(
                        title: 'Est. Savings',
                        value: '\$${estimatedSavings.toStringAsFixed(2)}',
                        subtitle: '$totalCalculations site calculations',
                        icon: Icons.savings,
                        color: Colors.teal,
                        onTap: onNavigateToHistory,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                // Quick Navigation Cards
                Text(
                  'Quick Tools',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _QuickToolCard(
                        icon: Icons.calculate_outlined,
                        title: 'Yield Calculator',
                        subtitle: 'Area & Rainfall',
                        color: Colors.indigo,
                        onTap: onNavigateToCalculator,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _QuickToolCard(
                        icon: Icons.people_outline,
                        title: 'Household Usage',
                        subtitle: 'Days of coverage',
                        color: Colors.orange,
                        onTap: onNavigateToUsage,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                // Recent Calculations
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Recent Calculations',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    TextButton(
                      onPressed: onNavigateToHistory,
                      child: const Text('View All'),
                    ),
                  ],
                ),
                if (recentRecords.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest
                          .withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Center(
                      child: Text(
                        'No calculations yet. Tap "Start Calculator" to begin!',
                        style: TextStyle(color: Colors.grey, fontSize: 13),
                      ),
                    ),
                  )
                else
                  Column(
                    children: recentRecords.map((rec) {
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(
                            color: theme.colorScheme.outlineVariant.withValues(
                              alpha: 0.6,
                            ),
                          ),
                        ),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Colors.blue.withValues(
                              alpha: 0.15,
                            ),
                            child: const Icon(
                              Icons.water_drop,
                              color: Colors.blue,
                            ),
                          ),
                          title: Text(
                            rec.label ?? rec.roofType.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                          subtitle: Text(
                            '${rec.roofAreaSqm.toStringAsFixed(0)} m² • ${rec.rainfallMm.toStringAsFixed(0)} mm rain',
                            style: const TextStyle(fontSize: 12),
                          ),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '${rec.waterHarvestedLitres.toStringAsFixed(0)} L',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  color: Colors.blue,
                                ),
                              ),
                              const Text(
                                'Harvested',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                          onTap: onNavigateToHistory,
                        ),
                      );
                    }).toList(),
                  ),

                const SizedBox(height: 20),

                // Best Practices Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.blue.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.blue.withValues(alpha: 0.2),
                    ),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.lightbulb, color: Colors.amber, size: 28),
                      SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Harvesting Formula Tip',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Volume (L) = Area (m²) × Rainfall (mm) × Runoff Efficiency. 1 mm of rain on 1 m² yields exactly 1 Liter of water at 100% efficiency.',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.black87,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _QuickToolCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _QuickToolCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: color.withValues(alpha: 0.08),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: color.withValues(alpha: 0.2)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14.0),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
