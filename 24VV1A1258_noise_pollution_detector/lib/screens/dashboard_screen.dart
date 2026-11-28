import 'dart:async';

import 'package:flutter/material.dart';
import '../models/noise_measurement.dart';
import '../repositories/measurement_repository.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/animated_noise_gauge.dart';
import '../widgets/noise_status_badge.dart';
import '../widgets/skeleton_loader.dart';
import '../widgets/statistic_card.dart';

class DashboardScreen extends StatefulWidget {
  final VoidCallback onStartMonitoring;
  final VoidCallback onViewHistory;

  const DashboardScreen({
    super.key,
    required this.onStartMonitoring,
    required this.onViewHistory,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  List<NoiseMeasurement> measurements = [];
  bool isLoading = true;
  bool isSyncing = false;
  int unsyncedCount = 0;
  String? syncNotice;

  @override
  void initState() {
    super.initState();
    unawaited(_loadLocal());
    unawaited(_syncNow());
  }

  Future<void> _loadLocal() async {
    final list = await MeasurementRepository.instance.getLocalMeasurements();
    final unsynced = await MeasurementRepository.instance.getUnsyncedCount();
    if (!mounted) return;
    setState(() {
      measurements = list;
      unsyncedCount = unsynced;
      isLoading = false;
    });
  }

  Future<void> _syncNow() async {
    if (isSyncing) return;
    if (mounted) setState(() => isSyncing = true);

    final result = await MeasurementRepository.instance.sync();
    final list = await MeasurementRepository.instance.getLocalMeasurements();
    final unsynced = await MeasurementRepository.instance.getUnsyncedCount();

    if (!mounted) return;
    setState(() {
      measurements = list;
      unsyncedCount = unsynced;
      isSyncing = false;
      isLoading = false;
      syncNotice = result.error == null
          ? null
          : 'Offline mode: showing saved local readings. ${result.error}';
    });
  }

  Future<void> fetchDashboardData() async {
    await _loadLocal();
    await _syncNow();
  }

  double get latestDb =>
      measurements.isNotEmpty ? measurements.first.decibel : 0.0;
  String get latestStatus =>
      measurements.isNotEmpty ? measurements.first.noiseLevel : 'READY';

  double get averageDb {
    if (measurements.isEmpty) return 0.0;
    final sum = measurements.fold(0.0, (acc, m) => acc + m.decibel);
    return sum / measurements.length;
  }

  double get maxDb {
    if (measurements.isEmpty) return 0.0;
    return measurements.fold(
      0.0,
      (max, m) => m.decibel > max ? m.decibel : max,
    );
  }

  int get highNoiseCount {
    return measurements.where((m) => m.decibel >= 70.0).length;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: fetchDashboardData,
          color: AppColors.primary,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _getGreeting(),
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondaryDark,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'NoiseGuard Dashboard',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimaryDark,
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    onPressed: fetchDashboardData,
                    icon: const Icon(
                      Icons.refresh_rounded,
                      color: AppColors.textSecondaryDark,
                    ),
                    tooltip: 'Refresh Data',
                  ),
                ],
              ),

              const SizedBox(height: 16),

              if (isSyncing)
                const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: LinearProgressIndicator(
                    minHeight: 2,
                    color: AppColors.primaryLight,
                  ),
                ),

              if (syncNotice != null)
                Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(
                      AppTheme.radiusSmall + 4,
                    ),
                    border: Border.all(
                      color: AppColors.warning.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.cloud_off_rounded,
                        color: AppColors.warning,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          syncNotice!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondaryDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              if (unsyncedCount > 0)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Text(
                    '$unsyncedCount reading(s) waiting to sync to MySQL.',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.warning,
                    ),
                  ),
                ),

              // Loading State
              if (isLoading) ...[
                const Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 30),
                    child: SkeletonLoader(
                      width: 220,
                      height: 220,
                      borderRadius: 110,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const SkeletonCardList(itemCount: 2),
              ],

              // Content State
              if (!isLoading) ...[
                // Main Gauge Card
                Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 24,
                    horizontal: 20,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.darkSurface,
                    borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
                    border: Border.all(
                      color: AppColors.getNoiseColor(
                        latestDb,
                      ).withValues(alpha: 0.3),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.getNoiseColor(
                          latestDb,
                        ).withValues(alpha: 0.08),
                        blurRadius: 20,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'LATEST READING',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.2,
                              color: AppColors.textSecondaryDark,
                            ),
                          ),
                          NoiseStatusBadge(
                            status: latestStatus,
                            decibel: latestDb,
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      AnimatedNoiseGauge(
                        decibel: latestDb,
                        status: latestStatus,
                        size: 200,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        measurements.isNotEmpty
                            ? 'Recorded at ${measurements.first.formattedTime} on ${measurements.first.formattedDate}'
                            : 'No readings recorded yet. Tap Start Monitoring.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondaryDark.withValues(
                            alpha: 0.8,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // Statistics Grid Title
                const Text(
                  'Summary Statistics',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimaryDark,
                  ),
                ),

                const SizedBox(height: 12),

                // Grid 1: Avg & Max
                Row(
                  children: [
                    Expanded(
                      child: StatisticCard(
                        title: 'Average Noise',
                        value: '${averageDb.toStringAsFixed(1)} dB',
                        icon: Icons.analytics_rounded,
                        color: AppColors.getNoiseColor(averageDb),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: StatisticCard(
                        title: 'Peak Noise',
                        value: '${maxDb.toStringAsFixed(1)} dB',
                        icon: Icons.graphic_eq_rounded,
                        color: AppColors.getNoiseColor(maxDb),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // Grid 2: Count & High Noise
                Row(
                  children: [
                    Expanded(
                      child: StatisticCard(
                        title: 'Total Readings',
                        value: '${measurements.length}',
                        icon: Icons.history_rounded,
                        color: AppColors.primary,
                        onTap: widget.onViewHistory,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: StatisticCard(
                        title: 'High Noise Events',
                        value: '$highNoiseCount',
                        icon: Icons.warning_amber_rounded,
                        color: AppColors.levelHigh,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 28),

                // Action Buttons
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton.icon(
                    onPressed: widget.onStartMonitoring,
                    icon: const Icon(Icons.mic_rounded, size: 22),
                    label: const Text('START LIVE MONITORING'),
                  ),
                ),

                const SizedBox(height: 12),

                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: OutlinedButton.icon(
                    onPressed: widget.onViewHistory,
                    icon: const Icon(Icons.history_rounded, size: 22),
                    label: const Text('VIEW MEASUREMENT HISTORY'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning ☀️';
    if (hour < 17) return 'Good Afternoon 🌤️';
    return 'Good Evening 🌙';
  }
}
