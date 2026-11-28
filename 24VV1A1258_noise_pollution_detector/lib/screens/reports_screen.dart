import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/noise_measurement.dart';
import '../repositories/measurement_repository.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_state.dart';
import '../widgets/statistic_card.dart';

enum ReportPeriod { today, week, month, all }

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  List<NoiseMeasurement> _all = [];
  bool _loading = true;
  bool _exporting = false;
  ReportPeriod _period = ReportPeriod.week;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await MeasurementRepository.instance.getLocalMeasurements();
      if (!mounted) return;
      setState(() {
        _all = list;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  DateTime? get _rangeStart {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    switch (_period) {
      case ReportPeriod.today:
        return today;
      case ReportPeriod.week:
        return today.subtract(const Duration(days: 6));
      case ReportPeriod.month:
        return today.subtract(const Duration(days: 29));
      case ReportPeriod.all:
        return null;
    }
  }

  List<NoiseMeasurement> get _filtered {
    final start = _rangeStart;
    if (start == null) return _all;
    return _all.where((item) => !item.dateTime.isBefore(start)).toList();
  }

  String get _periodLabel {
    switch (_period) {
      case ReportPeriod.today:
        return 'Today';
      case ReportPeriod.week:
        return 'Last 7 days';
      case ReportPeriod.month:
        return 'Last 30 days';
      case ReportPeriod.all:
        return 'All time';
    }
  }

  double get _average {
    final data = _filtered;
    if (data.isEmpty) return 0.0;
    return data.fold(0.0, (sum, item) => sum + item.decibel) / data.length;
  }

  double get _peak {
    final data = _filtered;
    if (data.isEmpty) return 0.0;
    return data.fold(
      0.0,
      (peak, item) => item.decibel > peak ? item.decibel : peak,
    );
  }

  int get _highEvents => _filtered.where((item) => item.decibel >= 70.0).length;

  double get _monitoringMinutes {
    final seconds = _filtered.fold<int>(
      0,
      (sum, item) => sum + (item.duration ?? 5),
    );
    return seconds / 60.0;
  }

  Future<void> _exportCsv() async {
    final data = _filtered;
    if (data.isEmpty) {
      _showMessage(
        'There are no readings in this period to export.',
        error: true,
      );
      return;
    }

    setState(() => _exporting = true);
    try {
      final buffer = StringBuffer();
      buffer.writeln(
        'date,time,decibel,noise_level,duration_seconds,latitude,longitude,location,synced',
      );
      for (final item in data) {
        final dt = item.dateTime;
        final date = '${dt.year}-${_two(dt.month)}-${_two(dt.day)}';
        final time = '${_two(dt.hour)}:${_two(dt.minute)}:${_two(dt.second)}';
        buffer.writeln(
          [
            date,
            time,
            item.decibel.toStringAsFixed(2),
            _escapeCsv(item.noiseLevel),
            (item.duration ?? 5).toString(),
            item.latitude?.toStringAsFixed(7) ?? '',
            item.longitude?.toStringAsFixed(7) ?? '',
            _escapeCsv(item.locationName ?? ''),
            item.synced ? 'yes' : 'no',
          ].join(','),
        );
      }

      final directory = await getTemporaryDirectory();
      final stamp = DateTime.now()
          .toIso8601String()
          .replaceAll(':', '-')
          .split('.')
          .first;
      final file = File(
        p.join(directory.path, 'noiseguard_${_period.name}_$stamp.csv'),
      );
      await file.writeAsString('\uFEFF${buffer.toString()}');

      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'text/csv')],
          subject: 'NoiseGuard report - $_periodLabel',
          text:
              'NoiseGuard $_periodLabel report: ${data.length} readings, ${_average.toStringAsFixed(1)} dB average, ${_peak.toStringAsFixed(1)} dB peak.',
        ),
      );

      _showMessage('CSV report prepared with ${data.length} readings.');
    } catch (error) {
      _showMessage('CSV export failed: $error', error: true);
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  void _showMessage(String message, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? AppColors.error : AppColors.success,
      ),
    );
  }

  static String _two(int value) => value.toString().padLeft(2, '0');

  static String _escapeCsv(String value) {
    if (value.contains(',') || value.contains('"') || value.contains('\n')) {
      return '"${value.replaceAll('"', '""')}"';
    }
    return value;
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filtered;
    final groups = _groupByDay(filtered);

    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      appBar: AppBar(
        title: const Text('Reports & Export'),
        actions: [
          IconButton(
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.error),
                  ),
                ),
              )
            : ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: ReportPeriod.values.map((period) {
                      return ChoiceChip(
                        label: Text(_labelFor(period)),
                        selected: _period == period,
                        onSelected: (_) => setState(() => _period = period),
                        selectedColor: AppColors.primary,
                        backgroundColor: AppColors.darkCard,
                        labelStyle: TextStyle(
                          fontSize: 12,
                          color: _period == period
                              ? Colors.white
                              : AppColors.textSecondaryDark,
                          fontWeight: _period == period
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),
                  if (filtered.isEmpty)
                    EmptyStateWidget(
                      title: 'No readings for $_periodLabel',
                      description:
                          'Record noise measurements or choose a wider reporting period.',
                      icon: Icons.description_outlined,
                    )
                  else ...[
                    Row(
                      children: [
                        Expanded(
                          child: StatisticCard(
                            title: 'Readings',
                            value: '${filtered.length}',
                            icon: Icons.history_rounded,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: StatisticCard(
                            title: 'Average',
                            value: '${_average.toStringAsFixed(1)} dB',
                            icon: Icons.analytics_rounded,
                            color: AppColors.getNoiseColor(_average),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: StatisticCard(
                            title: 'Peak',
                            value: '${_peak.toStringAsFixed(1)} dB',
                            icon: Icons.graphic_eq_rounded,
                            color: AppColors.getNoiseColor(_peak),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: StatisticCard(
                            title: 'High Events',
                            value: '$_highEvents',
                            icon: Icons.warning_amber_rounded,
                            color: AppColors.levelHigh,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '${_monitoringMinutes.toStringAsFixed(1)} monitoring minutes in $_periodLabel.',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondaryDark,
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton.icon(
                        onPressed: _exporting ? null : _exportCsv,
                        icon: _exporting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.ios_share_rounded),
                        label: const Text('EXPORT CSV REPORT'),
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Daily Breakdown',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimaryDark,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ...groups.entries.map(
                      (entry) => _dayCard(entry.key, entry.value),
                    ),
                  ],
                ],
              ),
      ),
    );
  }

  String _labelFor(ReportPeriod period) {
    switch (period) {
      case ReportPeriod.today:
        return 'Today';
      case ReportPeriod.week:
        return '7 days';
      case ReportPeriod.month:
        return '30 days';
      case ReportPeriod.all:
        return 'All time';
    }
  }

  Map<String, List<NoiseMeasurement>> _groupByDay(List<NoiseMeasurement> data) {
    final map = <String, List<NoiseMeasurement>>{};
    for (final item in data) {
      final dt = item.dateTime;
      final key = '${dt.year}-${_two(dt.month)}-${_two(dt.day)}';
      map.putIfAbsent(key, () => []).add(item);
    }
    final sortedKeys = map.keys.toList()..sort((a, b) => b.compareTo(a));
    return {for (final key in sortedKeys) key: map[key]!};
  }

  Widget _dayCard(String day, List<NoiseMeasurement> items) {
    final avg =
        items.fold(0.0, (sum, item) => sum + item.decibel) / items.length;
    final peak = items.fold(
      0.0,
      (max, item) => item.decibel > max ? item.decibel : max,
    );
    final high = items.where((item) => item.decibel >= 70.0).length;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.getNoiseColor(avg).withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
              ),
              child: Center(
                child: Text(
                  day.substring(8),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimaryDark,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    day,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimaryDark,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${items.length} readings • avg ${avg.toStringAsFixed(1)} dB • peak ${peak.toStringAsFixed(1)} dB',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondaryDark,
                    ),
                  ),
                ],
              ),
            ),
            if (high > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.levelHigh.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$high high',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: AppColors.levelHigh,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
