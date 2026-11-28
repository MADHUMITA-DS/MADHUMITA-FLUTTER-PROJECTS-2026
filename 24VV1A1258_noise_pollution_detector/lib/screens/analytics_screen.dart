import 'dart:async';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../models/noise_measurement.dart';
import '../repositories/measurement_repository.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_state.dart';
import '../widgets/error_view.dart';
import '../widgets/skeleton_loader.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  List<NoiseMeasurement> measurements = [];
  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    unawaited(_loadLocal());
    unawaited(_syncNow());
  }

  Future<void> _loadLocal() async {
    try {
      final list = await MeasurementRepository.instance.getLocalMeasurements();
      if (!mounted) return;
      setState(() {
        measurements = list;
        errorMessage = null;
        isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        errorMessage = error.toString();
        isLoading = false;
      });
    }
  }

  Future<void> _syncNow() async {
    await MeasurementRepository.instance.sync();
    await _loadLocal();
  }

  Future<void> fetchAnalyticsData() async {
    if (!mounted) return;
    setState(() {
      isLoading = measurements.isEmpty;
      errorMessage = null;
    });
    await _loadLocal();
    await _syncNow();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      appBar: AppBar(
        title: const Text('Analytics & Trends'),
        actions: [
          IconButton(
            onPressed: fetchAnalyticsData,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: fetchAnalyticsData,
          color: AppColors.primary,
          child: isLoading
              ? const Padding(
                  padding: EdgeInsets.all(20),
                  child: SkeletonCardList(itemCount: 4),
                )
              : errorMessage != null
              ? ErrorView(message: errorMessage!, onRetry: fetchAnalyticsData)
              : measurements.isEmpty
              ? const EmptyStateWidget(
                  title: 'No Analytics Data Available',
                  description:
                      'Record noise measurements to unlock interactive acoustic trend graphs.',
                  icon: Icons.bar_chart_rounded,
                )
              : ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    // Chart Card
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.darkSurface,
                        borderRadius: BorderRadius.circular(
                          AppTheme.radiusLarge,
                        ),
                        border: Border.all(color: AppColors.darkBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'NOISE TREND (RECENT READINGS)',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1,
                                  color: AppColors.textSecondaryDark,
                                ),
                              ),
                              Icon(
                                Icons.show_chart_rounded,
                                color: AppColors.primaryLight,
                                size: 20,
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          SizedBox(
                            height: 220,
                            child: LineChart(_buildLineChartData()),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Distribution Card
                    const Text(
                      'Noise Level Exposure Breakdown',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimaryDark,
                      ),
                    ),

                    const SizedBox(height: 12),

                    _buildDistributionSection(),

                    const SizedBox(height: 24),

                    // WHO Standards Guide
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.darkSurface,
                        borderRadius: BorderRadius.circular(
                          AppTheme.radiusMedium,
                        ),
                        border: Border.all(color: AppColors.darkBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(
                                Icons.health_and_safety_rounded,
                                color: AppColors.accent,
                              ),
                              SizedBox(width: 10),
                              Text(
                                'WHO Environmental Noise Limits',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimaryDark,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          _guideRow(
                            '< 50 dB',
                            'Safe / Quiet Zone',
                            AppColors.levelSafe,
                          ),
                          _guideRow(
                            '50 - 70 dB',
                            'Moderate / Residential Daytime',
                            AppColors.levelModerate,
                          ),
                          _guideRow(
                            '70 - 85 dB',
                            'High / Heavy Traffic & Industrial',
                            AppColors.levelHigh,
                          ),
                          _guideRow(
                            '> 85 dB',
                            'Critical / Hearing Damage Risk',
                            AppColors.levelCritical,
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

  LineChartData _buildLineChartData() {
    // Reverse to chronological order (oldest to newest)
    final recent = measurements.take(15).toList().reversed.toList();

    final spots = <FlSpot>[];
    for (int i = 0; i < recent.length; i++) {
      spots.add(FlSpot(i.toDouble(), recent[i].decibel));
    }

    return LineChartData(
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        getDrawingHorizontalLine: (value) => FlLine(
          color: AppColors.darkBorder.withValues(alpha: 0.4),
          strokeWidth: 1,
        ),
      ),
      titlesData: FlTitlesData(
        rightTitles: const AxisTitles(
          sideTitles: SideTitles(showTitles: false),
        ),
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        bottomTitles: const AxisTitles(
          sideTitles: SideTitles(showTitles: false),
        ),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 36,
            getTitlesWidget: (value, meta) {
              return Text(
                '${value.toInt()}',
                style: const TextStyle(
                  color: AppColors.textSecondaryDark,
                  fontSize: 10,
                ),
              );
            },
          ),
        ),
      ),
      borderData: FlBorderData(show: false),
      minY: 20,
      maxY: 120,
      lineBarsData: [
        LineChartBarData(
          spots: spots,
          isCurved: true,
          color: AppColors.primaryLight,
          barWidth: 3,
          isStrokeCapRound: true,
          dotData: FlDotData(
            show: true,
            getDotPainter: (spot, percent, barData, index) =>
                FlDotCirclePainter(
                  radius: 4,
                  color: AppColors.getNoiseColor(spot.y),
                  strokeWidth: 2,
                  strokeColor: Colors.white,
                ),
          ),
          belowBarData: BarAreaData(
            show: true,
            color: AppColors.primary.withValues(alpha: 0.15),
          ),
        ),
      ],
    );
  }

  Widget _buildDistributionSection() {
    final safeCount = measurements.where((m) => m.decibel < 50.0).length;
    final modCount = measurements
        .where((m) => m.decibel >= 50.0 && m.decibel < 70.0)
        .length;
    final highCount = measurements
        .where((m) => m.decibel >= 70.0 && m.decibel < 85.0)
        .length;
    final critCount = measurements.where((m) => m.decibel >= 85.0).length;
    final total = measurements.isEmpty ? 1 : measurements.length;

    return Column(
      children: [
        _distributionBar(
          'Safe (<50 dB)',
          safeCount,
          total,
          AppColors.levelSafe,
        ),
        const SizedBox(height: 10),
        _distributionBar(
          'Moderate (50-70 dB)',
          modCount,
          total,
          AppColors.levelModerate,
        ),
        const SizedBox(height: 10),
        _distributionBar(
          'High (70-85 dB)',
          highCount,
          total,
          AppColors.levelHigh,
        ),
        const SizedBox(height: 10),
        _distributionBar(
          'Critical (>85 dB)',
          critCount,
          total,
          AppColors.levelCritical,
        ),
      ],
    );
  }

  Widget _distributionBar(String label, int count, int total, Color color) {
    final percent = (count / total).clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.darkSurface,
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
        border: Border.all(color: AppColors.darkBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimaryDark,
                ),
              ),
              Text(
                '$count (${(percent * 100).toStringAsFixed(0)}%)',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: percent,
              minHeight: 8,
              backgroundColor: AppColors.darkBorder.withValues(alpha: 0.4),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ],
      ),
    );
  }

  Widget _guideRow(String range, String desc, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: color.withValues(alpha: 0.4)),
            ),
            child: Text(
              range,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              desc,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondaryDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
