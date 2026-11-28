import 'package:flutter/material.dart';
import '../services/history_service.dart';

class UsageScreen extends StatefulWidget {
  final VoidCallback onNavigateToCalculator;

  const UsageScreen({super.key, required this.onNavigateToCalculator});

  @override
  State<UsageScreen> createState() => _UsageScreenState();
}

class _UsageScreenState extends State<UsageScreen> {
  int _householdMembers = 4;
  bool _includeToiletFlushing = true; // 25 L/person/day
  bool _includeLaundry = true; // 20 L/person/day
  bool _includeGarden = true; // 35 L/day total
  bool _includeCarWash = false; // 15 L/day average

  double get _dailyDemandLitres {
    double total = 0;
    if (_includeToiletFlushing) total += _householdMembers * 25.0;
    if (_includeLaundry) total += _householdMembers * 20.0;
    if (_includeGarden) total += 35.0;
    if (_includeCarWash) total += 15.0;
    return total;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final historyService = HistoryService.instance;

    return ListenableBuilder(
      listenable: historyService,
      builder: (context, _) {
        final availableLitres = historyService.totalWaterHarvestedLitres > 0
            ? historyService.totalWaterHarvestedLitres
            : 5000.0; // Default demo pool if empty

        final dailyDemand = _dailyDemandLitres;
        final coverageDays = dailyDemand > 0
            ? (availableLitres / dailyDemand)
            : 0.0;

        return Scaffold(
          appBar: AppBar(title: const Text('Water Usage & Coverage')),
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 12.0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.orange.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.orange.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.waterfall_chart,
                          color: Colors.orange,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Household Demand Planner',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'See how many days your harvested rainwater can supply non-potable household activities.',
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

                const SizedBox(height: 20),

                // Household Size Slider
                Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(color: theme.colorScheme.outlineVariant),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Household Members',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primaryContainer,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '$_householdMembers People',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: theme.colorScheme.onPrimaryContainer,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Slider(
                          value: _householdMembers.toDouble(),
                          min: 1,
                          max: 10,
                          divisions: 9,
                          label: '$_householdMembers',
                          onChanged: (val) {
                            setState(() {
                              _householdMembers = val.round();
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 14),

                // Water Activities Checkboxes
                Text(
                  'Non-Potable Activities',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(color: theme.colorScheme.outlineVariant),
                  ),
                  child: Column(
                    children: [
                      SwitchListTile(
                        secondary: const Icon(Icons.wc, color: Colors.blue),
                        title: const Text('Toilet Flushing'),
                        subtitle: const Text('~25 Liters / person / day'),
                        value: _includeToiletFlushing,
                        onChanged: (val) =>
                            setState(() => _includeToiletFlushing = val),
                      ),
                      const Divider(height: 1),
                      SwitchListTile(
                        secondary: const Icon(
                          Icons.local_laundry_service,
                          color: Colors.indigo,
                        ),
                        title: const Text('Laundry & Washing Machine'),
                        subtitle: const Text('~20 Liters / person / day'),
                        value: _includeLaundry,
                        onChanged: (val) =>
                            setState(() => _includeLaundry = val),
                      ),
                      const Divider(height: 1),
                      SwitchListTile(
                        secondary: const Icon(Icons.yard, color: Colors.green),
                        title: const Text('Garden & Plant Watering'),
                        subtitle: const Text('~35 Liters / day'),
                        value: _includeGarden,
                        onChanged: (val) =>
                            setState(() => _includeGarden = val),
                      ),
                      const Divider(height: 1),
                      SwitchListTile(
                        secondary: const Icon(
                          Icons.directions_car,
                          color: Colors.amber,
                        ),
                        title: const Text('Car & Surface Washing'),
                        subtitle: const Text('~15 Liters / day average'),
                        value: _includeCarWash,
                        onChanged: (val) =>
                            setState(() => _includeCarWash = val),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // Output Coverage Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.teal.shade700, Colors.blue.shade800],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'Rainwater Supply Coverage',
                        style: TextStyle(color: Colors.white70, fontSize: 14),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${coverageDays.toStringAsFixed(1)} Days',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 34,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Based on ${availableLitres.toStringAsFixed(0)} L harvested pool',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                      const Divider(color: Colors.white24, height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          Column(
                            children: [
                              const Text(
                                'Daily Demand',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${dailyDemand.toStringAsFixed(0)} L/day',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                          Container(
                            width: 1,
                            height: 32,
                            color: Colors.white24,
                          ),
                          Column(
                            children: [
                              const Text(
                                'Monthly Demand',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${(dailyDemand * 30).toStringAsFixed(0)} L/mo',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // Rainwater Harvesting Tips
                Text(
                  'Harvesting Best Practices',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                const _TipCard(
                  icon: Icons.filter_alt,
                  title: '1. First Flush Diverter',
                  description:
                      'Diverts the initial 1-2 mm of rainfall containing dust, pollen, and debris away from your main tank.',
                  color: Colors.blue,
                ),
                const SizedBox(height: 8),
                const _TipCard(
                  icon: Icons.grid_on,
                  title: '2. Stainless Mesh Leaf Strainer',
                  description:
                      'Install wire mesh strainers on gutters and tank inlet to keep leaves and organic matter out.',
                  color: Colors.green,
                ),
                const SizedBox(height: 8),
                const _TipCard(
                  icon: Icons.bug_report,
                  title: '3. Mosquito & Insect Screens',
                  description:
                      'Ensure overflow and air vents are fitted with fine mosquito-proof mesh (< 1 mm aperture).',
                  color: Colors.amber,
                ),
                const SizedBox(height: 8),
                const _TipCard(
                  icon: Icons.sanitizer,
                  title: '4. Non-Potable vs Potable Use',
                  description:
                      'Raw harvested rainwater is great for gardens, toilets, and laundry. For drinking, multi-stage filtration and UV disinfection are necessary.',
                  color: Colors.purple,
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _TipCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final Color color;

  const _TipCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.withValues(alpha: 0.2)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: const TextStyle(fontSize: 12, color: Colors.black87),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
