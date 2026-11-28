import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../models/models.dart';
import '../repositories/habit_repository.dart';
import '../repositories/stats_repository.dart';
import '../repositories/user_repository.dart';
import '../theme/app_colors.dart';
import '../widgets/impact_metric_card.dart';

/// Analytics Screen with real fl_chart weekly bar charts, category distribution,
/// and scientific impact calculations based on SQLite data.
class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  final StatsRepository _statsRepo = StatsRepository();
  final HabitRepository _habitRepo = HabitRepository();
  final UserRepository _userRepo = UserRepository();

  List<Map<String, dynamic>> _weeklyData = [];
  Map<String, double> _categoryDist = {};
  Map<String, dynamic>? _impactData;
  List<Habit> _habits = [];
  List<EcoSession> _recentSessions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAnalytics();
  }

  Future<void> _loadAnalytics() async {
    try {
      final userId = await _userRepo.getActiveUserId();
      if (userId == null) {
        if (mounted) setState(() => _isLoading = false);
        return;
      }

      final weekly = await _statsRepo.getWeeklyCompletionData(userId);
      final catDist = await _statsRepo.getCategoryDistribution(userId);
      final habits = await _habitRepo.getHabitsForUser(userId);
      final impact = await _statsRepo.getEnvironmentalImpact(userId, habits);
      final sessions = await _statsRepo.getEcoSessions(userId);

      if (mounted) {
        setState(() {
          _weeklyData = weekly;
          _categoryDist = catDist;
          _habits = habits;
          _impactData = impact;
          _recentSessions = sessions;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('[Analytics] Error loading stats: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.surfaceDark : Colors.white;
    final cardBorder = isDark ? AppColors.borderDark : AppColors.borderLight;

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: AppColors.forestEmerald));
    }

    final totalCompletions = _impactData?['totalCompletions'] ?? 0;
    final totalCO2 = (_impactData?['totalCO2Kg'] as num?)?.toDouble() ?? 0.0;
    final trees = (_impactData?['treesEquivalent'] as num?)?.toDouble() ?? 0.0;
    final miles = (_impactData?['carMilesAvoided'] as num?)?.toDouble() ?? 0.0;
    final water = (_impactData?['waterSavedLiters'] as num?)?.toDouble() ?? 0.0;

    final currentStreak = _habits.fold<int>(0, (max, h) => h.currentStreak > max ? h.currentStreak : max);
    final longestStreak = _habits.fold<int>(0, (max, h) => h.longestStreak > max ? h.longestStreak : max);

    // Weekly max for chart scale
    int maxDaily = 4;
    for (final w in _weeklyData) {
      final count = w['count'] as int;
      if (count > maxDaily) maxDaily = count;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Impact & Analytics', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 22)),
      ),
      body: RefreshIndicator(
        color: AppColors.forestEmerald,
        onRefresh: _loadAnalytics,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Weekly Activity Bar Chart Card
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: cardBorder),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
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
                              'Weekly Activity',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: isDark ? Colors.white : AppColors.forestDeep,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Habits completed per day',
                              style: TextStyle(fontSize: 11, color: isDark ? AppColors.textMutedDark : AppColors.textSecondaryLight),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.forestEmerald.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '$totalCompletions All-Time',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: AppColors.forestEmerald,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 26),

                    // fl_chart Bar Chart
                    SizedBox(
                      height: 180,
                      child: BarChart(
                        BarChartData(
                          maxY: (maxDaily + 1).toDouble(),
                          barTouchData: BarTouchData(
                            enabled: true,
                            touchTooltipData: BarTouchTooltipData(
                              getTooltipColor: (_) => AppColors.forestDeep,
                              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                                final dayData = _weeklyData[group.x.toInt()];
                                return BarTooltipItem(
                                  '${dayData['day']}: ${rod.toY.toInt()} completed',
                                  const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                                );
                              },
                            ),
                          ),
                          titlesData: FlTitlesData(
                            show: true,
                            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            leftTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 24,
                                getTitlesWidget: (val, meta) {
                                  if (val % 2 != 0 && val != 0) return const SizedBox();
                                  return Text(
                                    val.toInt().toString(),
                                    style: TextStyle(
                                      color: isDark ? Colors.white38 : Colors.black38,
                                      fontSize: 10,
                                    ),
                                  );
                                },
                              ),
                            ),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                getTitlesWidget: (val, meta) {
                                  final idx = val.toInt();
                                  if (idx >= 0 && idx < _weeklyData.length) {
                                    final day = _weeklyData[idx];
                                    final isToday = day['isToday'] as bool;
                                    return Padding(
                                      padding: const EdgeInsets.only(top: 8),
                                      child: Text(
                                        day['day'] as String,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: isToday ? FontWeight.bold : FontWeight.w500,
                                          color: isToday
                                              ? AppColors.forestEmerald
                                              : (isDark ? Colors.white54 : Colors.black54),
                                        ),
                                      ),
                                    );
                                  }
                                  return const SizedBox();
                                },
                              ),
                            ),
                          ),
                          gridData: FlGridData(
                            show: true,
                            drawVerticalLine: false,
                            horizontalInterval: 1,
                            getDrawingHorizontalLine: (_) => FlLine(
                              color: isDark ? Colors.white10 : Colors.black12,
                              strokeWidth: 0.8,
                            ),
                          ),
                          borderData: FlBorderData(show: false),
                          barGroups: List.generate(_weeklyData.length, (i) {
                            final count = (_weeklyData[i]['count'] as int).toDouble();
                            final isToday = _weeklyData[i]['isToday'] as bool;

                            return BarChartGroupData(
                              x: i,
                              barRods: [
                                BarChartRodData(
                                  toY: count,
                                  color: isToday
                                      ? AppColors.forestEmerald
                                      : (isDark ? const Color(0xFF2C4A3A) : AppColors.mintSoft),
                                  width: 18,
                                  borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                                ),
                              ],
                            );
                          }),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Scientific Environmental Equivalencies Header
              Text(
                'Scientific Impact Equivalencies',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : AppColors.forestDeep,
                ),
              ),
              const SizedBox(height: 10),

              // Equivalencies Grid
              Row(
                children: [
                  Expanded(
                    child: ImpactMetricCard(
                      title: 'Carbon Offset',
                      value: totalCO2.toStringAsFixed(1),
                      unit: 'kg',
                      icon: Icons.cloud_done_outlined,
                      color: AppColors.forestMedium,
                      subtitle: 'Direct CO₂',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ImpactMetricCard(
                      title: 'Trees Equivalent',
                      value: trees.toStringAsFixed(1),
                      unit: 'trees',
                      icon: Icons.park_outlined,
                      color: AppColors.sage,
                      subtitle: 'Annual absorp.',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: ImpactMetricCard(
                      title: 'Car Miles Avoided',
                      value: miles.toStringAsFixed(0),
                      unit: 'mi',
                      icon: Icons.directions_car_outlined,
                      color: AppColors.water,
                      subtitle: 'Zero-emission',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ImpactMetricCard(
                      title: 'Water Conserved',
                      value: water.toStringAsFixed(0),
                      unit: 'L',
                      icon: Icons.water_drop_outlined,
                      color: AppColors.water,
                      subtitle: 'Resource saved',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),

              // Streak & Consistency Card
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: cardBorder),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.flame.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(Icons.local_fire_department, color: AppColors.flame, size: 32),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Streak Consistency',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Current streak: $currentStreak days • Longest streak: $longestStreak days',
                            style: TextStyle(fontSize: 12, color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              // Category Breakdown Section
              Text(
                'Completions by Category',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : AppColors.forestDeep,
                ),
              ),
              const SizedBox(height: 12),

              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: cardBorder),
                ),
                child: Column(
                  children: HabitCategories.all.map((cat) {
                    final count = (_categoryDist[cat.id] ?? 0.0).toInt();
                    final maxCount = totalCompletions == 0 ? 1 : totalCompletions;
                    final ratio = (count / maxCount).clamp(0.0, 1.0);

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Text(cat.emoji),
                                  const SizedBox(width: 8),
                                  Text(
                                    cat.name,
                                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                                  ),
                                ],
                              ),
                              Text(
                                '$count actions',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: ratio,
                              minHeight: 8,
                              backgroundColor: isDark ? const Color(0xFF1E2D23) : const Color(0xFFEFF4F0),
                              color: cat.color,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),

              // Recent Eco Stopwatch Sessions
              if (_recentSessions.isNotEmpty) ...[
                const SizedBox(height: 22),
                Text(
                  'Recent Stopwatch Actions',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : AppColors.forestDeep,
                  ),
                ),
                const SizedBox(height: 10),
                ...List.generate(
                  _recentSessions.take(5).length,
                  (i) {
                    final s = _recentSessions[i];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: cardBorder),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.timer_outlined, color: AppColors.forestEmerald, size: 20),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(s.activityName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                Text(
                                  '${s.durationSeconds ~/ 60}m ${s.durationSeconds % 60}s • ${s.co2Saved} kg CO₂',
                                  style: TextStyle(fontSize: 11, color: isDark ? AppColors.textMutedDark : AppColors.textSecondaryLight),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.forestEmerald.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '+${s.xpEarned} XP',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: AppColors.forestEmerald),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
