import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

class EnvironmentalAlert {
  final String title;
  final String description;
  final String timeAgo;
  final IconData icon;
  final Color color;
  final String category;
  final String severity; // Normal, Warning, Critical

  const EnvironmentalAlert({
    required this.title,
    required this.description,
    required this.timeAgo,
    required this.icon,
    required this.color,
    required this.category,
    required this.severity,
  });
}

class AlertsScreen extends StatefulWidget {
  const AlertsScreen({super.key});

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  String _selectedCategory = 'ALL';

  final List<EnvironmentalAlert> _alerts = const [
    EnvironmentalAlert(
      title: 'Acoustic Noise Surge Detected',
      description: 'Acoustic decibel exceeded 86.4 dB threshold in Zone A.',
      timeAgo: '12 min ago',
      icon: Icons.graphic_eq_rounded,
      color: AppColors.noiseMain,
      category: 'NOISE',
      severity: 'CRITICAL',
    ),
    EnvironmentalAlert(
      title: 'Structural Vibration Oscillations',
      description: 'Machinery mount velocity reached 5.2 mm/s (Class C limit).',
      timeAgo: '35 min ago',
      icon: Icons.vibration_rounded,
      color: AppColors.vibrationMain,
      category: 'VIBRATION',
      severity: 'WARNING',
    ),
    EnvironmentalAlert(
      title: 'Radiation Baseline Stabilized',
      description: 'Ambient gamma scintillation stabilized at normal 0.14 µSv/h.',
      timeAgo: '1h 10m ago',
      icon: Icons.radar_rounded,
      color: AppColors.radiationMain,
      category: 'RADIATION',
      severity: 'NORMAL',
    ),
    EnvironmentalAlert(
      title: 'MySQL Telemetry Synchronized',
      description: '14 local environmental samples synced with backend.',
      timeAgo: '2h ago',
      icon: Icons.cloud_done_rounded,
      color: AppColors.statusSafe,
      category: 'SYSTEM',
      severity: 'NORMAL',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final filtered = _selectedCategory == 'ALL'
        ? _alerts
        : _alerts.where((a) => a.category == _selectedCategory).toList();

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.warmIvory,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Environmental Notifications',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: isDark
                              ? AppColors.textPrimaryDark
                              : AppColors.deepEspresso,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Active safety advisories and sensory anomaly alerts',
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark
                              ? AppColors.textSecondaryDark
                              : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.primaryCoral.withValues(alpha: 0.12),
                      borderRadius:
                          BorderRadius.circular(AppTheme.radiusPill),
                      border: Border.all(
                        color: AppColors.primaryCoral.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Text(
                      '${_alerts.length} Total Alerts',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryCoral,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // Filter Chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _filterChip('ALL', 'All Events'),
                    const SizedBox(width: 8),
                    _filterChip('NOISE', 'Noise Alerts'),
                    const SizedBox(width: 8),
                    _filterChip('VIBRATION', 'Vibration Alerts'),
                    const SizedBox(width: 8),
                    _filterChip('RADIATION', 'Radiation Alerts'),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              Expanded(
                child: ListView.builder(
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final alert = filtered[index];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.darkSurface
                            : AppColors.whiteCard,
                        borderRadius:
                            BorderRadius.circular(AppTheme.radiusLarge),
                        border: Border.all(
                          color: alert.color.withValues(alpha: 0.3),
                          width: 1.2,
                        ),
                        boxShadow: isDark ? [] : AppColors.cardShadow,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: alert.color.withValues(alpha: 0.12),
                              borderRadius:
                                  BorderRadius.circular(AppTheme.radiusMedium),
                            ),
                            child: Icon(alert.icon,
                                color: alert.color, size: 22),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        alert.title,
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w800,
                                          color: isDark
                                              ? AppColors.textPrimaryDark
                                              : AppColors.deepEspresso,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      alert.timeAgo,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: isDark
                                            ? AppColors.textSecondaryDark
                                            : AppColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  alert.description,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isDark
                                        ? AppColors.textSecondaryDark
                                        : AppColors.textSecondary,
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _filterChip(String key, String label) {
    final selected = _selectedCategory == key;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => setState(() => _selectedCategory = key),
      selectedColor: AppColors.primaryCoral,
      backgroundColor: AppColors.whiteCard,
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: selected ? FontWeight.bold : FontWeight.w600,
        color: selected ? Colors.white : AppColors.textSecondary,
      ),
    );
  }
}

