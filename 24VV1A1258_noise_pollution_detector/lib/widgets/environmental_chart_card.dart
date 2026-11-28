import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

enum ChartPeriod { daily, weekly, monthly }

class EnvironmentalChartCard extends StatefulWidget {
  final List<double> noiseTrend;
  final List<double> vibrationTrend;
  final List<double> radiationTrend;

  const EnvironmentalChartCard({
    super.key,
    required this.noiseTrend,
    required this.vibrationTrend,
    required this.radiationTrend,
  });

  @override
  State<EnvironmentalChartCard> createState() => _EnvironmentalChartCardState();
}

class _EnvironmentalChartCardState extends State<EnvironmentalChartCard> {
  ChartPeriod _selectedPeriod = ChartPeriod.daily;
  bool _showNoise = true;
  bool _showVibration = true;
  bool _showRadiation = true;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return RepaintBoundary(
      child: Container(
        padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.whiteCard,
        borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
          width: 1.2,
        ),
        boxShadow: isDark ? [] : AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header & Period Selector
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Multi-Sensor Telemetry Trends',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: isDark
                          ? AppColors.textPrimaryDark
                          : AppColors.deepEspresso,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Real-time comparative environmental analysis',
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark
                          ? AppColors.textSecondaryDark
                          : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              // Period Selector Segment
              Container(
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkCard : AppColors.warmIvory,
                  borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                  border: Border.all(
                    color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                  ),
                ),
                padding: const EdgeInsets.all(3),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: ChartPeriod.values.map((period) {
                    final isSelected = _selectedPeriod == period;
                    return GestureDetector(
                      onTap: () => setState(() => _selectedPeriod = period),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primaryCoral
                              : Colors.transparent,
                          borderRadius:
                              BorderRadius.circular(AppTheme.radiusPill),
                        ),
                        child: Text(
                          period.name[0].toUpperCase() +
                              period.name.substring(1),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.w600,
                            color: isSelected
                                ? Colors.white
                                : (isDark
                                    ? AppColors.textSecondaryDark
                                    : AppColors.textSecondary),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Sensor Filter Toggles / Legend
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _buildLegendPill(
                'Noise (dB)',
                AppColors.noiseMain,
                _showNoise,
                () => setState(() => _showNoise = !_showNoise),
              ),
              _buildLegendPill(
                'Vibration (mm/s ×10)',
                AppColors.vibrationMain,
                _showVibration,
                () => setState(() => _showVibration = !_showVibration),
              ),
              _buildLegendPill(
                'Radiation (µSv/h ×100)',
                AppColors.radiationMain,
                _showRadiation,
                () => setState(() => _showRadiation = !_showRadiation),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Chart Canvas
          SizedBox(
            height: 220,
            child: LineChart(
              LineChartData(
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 25,
                  getDrawingHorizontalLine: (value) => FlLine(
                    color: isDark
                        ? AppColors.darkBorder.withValues(alpha: 0.3)
                        : AppColors.lightBorder.withValues(alpha: 0.6),
                    strokeWidth: 1,
                    dashArray: [4, 4],
                  ),
                ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 32,
                      interval: 25,
                      getTitlesWidget: (val, meta) => Text(
                        val.toInt().toString(),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? AppColors.textSecondaryDark
                              : AppColors.textMuted,
                        ),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 24,
                      interval: 1,
                      getTitlesWidget: (val, meta) {
                        final idx = val.toInt();
                        if (idx % 2 != 0) return const SizedBox.shrink();
                        final labels = _getLabels();
                        if (idx >= 0 && idx < labels.length) {
                          return Text(
                            labels[idx],
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? AppColors.textSecondaryDark
                                  : AppColors.textMuted,
                            ),
                          );
                        }
                        return const SizedBox.shrink();
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                minX: 0,
                maxX: 6,
                minY: 0,
                maxY: 120,
                lineBarsData: [
                  if (_showNoise)
                    _buildLineBar(
                      _getNoiseData(),
                      AppColors.noiseMain,
                      isFilled: true,
                    ),
                  if (_showVibration)
                    _buildLineBar(
                      _getVibrationData(),
                      AppColors.vibrationMain,
                    ),
                  if (_showRadiation)
                    _buildLineBar(
                      _getRadiationData(),
                      AppColors.radiationMain,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),);
  }

  Widget _buildLegendPill(
      String label, Color color, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: active ? color.withValues(alpha: 0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(AppTheme.radiusPill),
          border: Border.all(
            color: active ? color : AppColors.lightBorder,
            width: active ? 1.4 : 1.0,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: active ? color : AppColors.textMuted,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: active ? FontWeight.bold : FontWeight.normal,
                color: active ? color : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  LineChartBarData _buildLineBar(List<FlSpot> spots, Color color,
      {bool isFilled = false}) {
    return LineChartBarData(
      spots: spots,
      isCurved: true,
      curveSmoothness: 0.35,
      color: color,
      barWidth: 2.6,
      isStrokeCapRound: true,
      dotData: const FlDotData(show: false),
      belowBarData: BarAreaData(
        show: isFilled,
        gradient: LinearGradient(
          colors: [
            color.withValues(alpha: 0.22),
            color.withValues(alpha: 0.0),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
    );
  }

  List<String> _getLabels() {
    switch (_selectedPeriod) {
      case ChartPeriod.daily:
        return ['00:00', '04:00', '08:00', '12:00', '16:00', '20:00', 'Now'];
      case ChartPeriod.weekly:
        return ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
      case ChartPeriod.monthly:
        return ['W1', 'W2', 'W3', 'W4', 'W5', 'W6', 'W7'];
    }
  }

  List<FlSpot> _getNoiseData() {
    if (widget.noiseTrend.length >= 7) {
      return List.generate(
          7, (i) => FlSpot(i.toDouble(), widget.noiseTrend[i].clamp(20.0, 115.0)));
    }
    return const [
      FlSpot(0, 48),
      FlSpot(1, 52),
      FlSpot(2, 68),
      FlSpot(3, 74),
      FlSpot(4, 62),
      FlSpot(5, 58),
      FlSpot(6, 65),
    ];
  }

  List<FlSpot> _getVibrationData() {
    // Scaled ×10 for visual comparability with 0-100 dB
    if (widget.vibrationTrend.length >= 7) {
      return List.generate(7,
          (i) => FlSpot(i.toDouble(), (widget.vibrationTrend[i] * 12.0).clamp(10.0, 95.0)));
    }
    return const [
      FlSpot(0, 22),
      FlSpot(1, 26),
      FlSpot(2, 34),
      FlSpot(3, 48),
      FlSpot(4, 38),
      FlSpot(5, 29),
      FlSpot(6, 32),
    ];
  }

  List<FlSpot> _getRadiationData() {
    // Scaled ×100 for visual comparability with 0-100 dB
    if (widget.radiationTrend.length >= 7) {
      return List.generate(
          7,
          (i) => FlSpot(
              i.toDouble(), (widget.radiationTrend[i] * 200.0).clamp(15.0, 85.0)));
    }
    return const [
      FlSpot(0, 28),
      FlSpot(1, 30),
      FlSpot(2, 29),
      FlSpot(3, 33),
      FlSpot(4, 31),
      FlSpot(5, 30),
      FlSpot(6, 32),
    ];
  }
}

