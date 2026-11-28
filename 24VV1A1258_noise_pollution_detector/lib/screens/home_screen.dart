import 'dart:async';
import 'package:flutter/material.dart';
import '../models/noise_measurement.dart';
import '../repositories/measurement_repository.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/animated_noise_gauge.dart';
import '../widgets/noise_status_badge.dart';
import '../widgets/statistic_card.dart';
import 'analytics_screen.dart';
import 'history_screen.dart';
import 'monitor_screen.dart';
import 'settings_screen.dart';

/// Standalone Home Screen that provides full dashboard capabilities
/// with self-contained navigation to all app features.
class HomeScreen extends StatefulWidget {
  final VoidCallback? onStartMonitoring;
  final VoidCallback? onViewHistory;

  const HomeScreen({
    super.key,
    this.onStartMonitoring,
    this.onViewHistory,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<NoiseMeasurement> _measurements = [];
  bool _isLoading = true;
  bool _isSyncing = false;
  int _unsyncedCount = 0;
  String? _syncNotice;

  @override
  void initState() {
    super.initState();
    unawaited(_loadData());
    unawaited(_syncData());
  }

  Future<void> _loadData() async {
    final list = await MeasurementRepository.instance.getLocalMeasurements();
    final unsynced = await MeasurementRepository.instance.getUnsyncedCount();
    if (!mounted) return;
    setState(() {
      _measurements = list;
      _unsyncedCount = unsynced;
      _isLoading = false;
    });
  }

  Future<void> _syncData() async {
    if (_isSyncing) return;
    if (mounted) setState(() => _isSyncing = true);

    final result = await MeasurementRepository.instance.sync();
    final list = await MeasurementRepository.instance.getLocalMeasurements();
    final unsynced = await MeasurementRepository.instance.getUnsyncedCount();

    if (!mounted) return;
    setState(() {
      _measurements = list;
      _unsyncedCount = unsynced;
      _isSyncing = false;
      _syncNotice = result.error == null
          ? null
          : 'Offline mode: showing local data. ${result.error}';
    });
  }

  double get _latestDb =>
      _measurements.isNotEmpty ? _measurements.first.decibel : 0.0;

  String get _latestStatus =>
      _measurements.isNotEmpty ? _measurements.first.noiseLevel : 'READY';

  double get _averageDb {
    if (_measurements.isEmpty) return 0.0;
    return _measurements.fold(0.0, (acc, m) => acc + m.decibel) /
        _measurements.length;
  }

  double get _peakDb {
    if (_measurements.isEmpty) return 0.0;
    return _measurements.fold(
      0.0,
      (max, m) => m.decibel > max ? m.decibel : max,
    );
  }

  int get _highEventsCount =>
      _measurements.where((m) => m.decibel >= 70.0).length;

  void _navigateToMonitor() {
    if (widget.onStartMonitoring != null) {
      widget.onStartMonitoring!();
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const MonitorScreen()),
      );
    }
  }

  void _navigateToHistory() {
    if (widget.onViewHistory != null) {
      widget.onViewHistory!();
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const HistoryScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      appBar: AppBar(
        title: const Text('NoiseGuard Home'),
        actions: [
          IconButton(
            icon: const Icon(Icons.tune_rounded),
            tooltip: 'Settings',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh',
            onPressed: () async {
              await _loadData();
              await _syncData();
            },
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            await _loadData();
            await _syncData();
          },
          color: AppColors.primary,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              if (_isSyncing)
                const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: LinearProgressIndicator(
                    minHeight: 2,
                    color: AppColors.primaryLight,
                  ),
                ),

              if (_syncNotice != null)
                Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
                    border: Border.all(
                      color: AppColors.warning.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.cloud_off_rounded,
                        color: AppColors.warning,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _syncNotice!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondaryDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              if (_unsyncedCount > 0)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    '$_unsyncedCount reading(s) pending sync.',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.warning,
                    ),
                  ),
                ),

              if (_isLoading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                )
              else ...[
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.darkSurface,
                  borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
                  border: Border.all(
                    color: AppColors.getNoiseColor(_latestDb).withValues(alpha: 0.3),
                    width: 1.5,
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'RECENT NOISE LEVEL',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.2,
                            color: AppColors.textSecondaryDark,
                          ),
                        ),
                        NoiseStatusBadge(
                          status: _latestStatus,
                          decibel: _latestDb,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    AnimatedNoiseGauge(
                      decibel: _latestDb,
                      status: _latestStatus,
                      size: 210,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _measurements.isNotEmpty
                          ? 'Last sampled at ${_measurements.first.formattedTime}'
                          : 'No readings recorded yet.',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondaryDark,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Statistics Section
              const Text(
                'Acoustic Metrics',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimaryDark,
                ),
              ),
              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: StatisticCard(
                      title: 'Average',
                      value: '${_averageDb.toStringAsFixed(1)} dB',
                      icon: Icons.analytics_rounded,
                      color: AppColors.getNoiseColor(_averageDb),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: StatisticCard(
                      title: 'Peak',
                      value: '${_peakDb.toStringAsFixed(1)} dB',
                      icon: Icons.graphic_eq_rounded,
                      color: AppColors.getNoiseColor(_peakDb),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: StatisticCard(
                      title: 'Total Readings',
                      value: '${_measurements.length}',
                      icon: Icons.history_rounded,
                      color: AppColors.primary,
                      onTap: _navigateToHistory,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: StatisticCard(
                      title: 'High Events (≥70 dB)',
                      value: '$_highEventsCount',
                      icon: Icons.warning_amber_rounded,
                      color: AppColors.levelHigh,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // Action Buttons
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton.icon(
                  onPressed: _navigateToMonitor,
                  icon: const Icon(Icons.mic_rounded, size: 22),
                  label: const Text('START LIVE DETECTION'),
                ),
              ),
              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _navigateToHistory,
                      icon: const Icon(Icons.history_rounded, size: 18),
                      label: const Text('HISTORY'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const AnalyticsScreen(),
                        ),
                      ),
                      icon: const Icon(Icons.bar_chart_rounded, size: 18),
                      label: const Text('ANALYTICS'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
        ),
      ),
    );
  }
}
