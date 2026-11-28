import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/theme/app_theme.dart';
import '../../../models/enums.dart';
import '../../../models/medication.dart';
import '../../../models/medication_log.dart';
import '../../../models/user.dart';
import '../../../providers/dashboard_providers.dart';
import '../../shared/glass_card.dart';

/// Screen 13 — Health & Adherence Analytics.
/// Daily medication adherence for one senior: a bar chart of the last 7 or 30
/// days, plus summary metrics and a per-day legend.
class AdherenceAnalyticsScreen extends ConsumerStatefulWidget {
  const AdherenceAnalyticsScreen({super.key, required this.senior});

  final User senior;

  @override
  ConsumerState<AdherenceAnalyticsScreen> createState() =>
      _AdherenceAnalyticsScreenState();
}

class _AdherenceAnalyticsScreenState
    extends ConsumerState<AdherenceAnalyticsScreen> {
  int _days = 7;

  @override
  Widget build(BuildContext context) {
    final seniorUid = widget.senior.uid;
    final medsAsync = ref.watch(allMedsProvider(seniorUid));
    final logsAsync = ref.watch(medLogsProvider(seniorUid));

    final meds = medsAsync.value ?? const <Medication>[];
    final logs = logsAsync.value ?? const <MedicationLog>[];

    final daily = _buildDailyAdherence(meds, logs, _days);

    return Scaffold(
      backgroundColor: AppColors.backgroundTint,
      appBar: AppBar(
        backgroundColor: AppColors.backgroundTint,
        elevation: 0,
        title: Text(
          'Adherence Analytics',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.deepSlateBlue,
              ),
        ),
      ),
      body: Stack(
        children: [
          _buildDecorations(),
          SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 32.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHeader(),
                  SizedBox(height: 20.h),
                  _buildRangeToggle(),
                  SizedBox(height: 20.h),
                  if (medsAsync.isLoading || logsAsync.isLoading)
                    _buildSkeleton()
                  else if (medsAsync.hasError || logsAsync.hasError)
                    _buildError()
                  else if (meds.isEmpty)
                    _buildNoMeds()
                  else
                    _buildChartSection(daily, meds, logs),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------- Data ----------

  List<_DayAdherence> _buildDailyAdherence(
    List<Medication> meds,
    List<MedicationLog> logs,
    int days,
  ) {
    final active = meds.where((m) => m.isActive).toList();
    final expectedPerDay = active.fold<int>(
      0,
      (sum, m) => sum + m.scheduleTimes.length,
    );

    final today = DateTime.now();
    final results = <_DayAdherence>[];
    for (var i = days - 1; i >= 0; i--) {
      final day = DateTime(today.year, today.month, today.day - i);
      final next = DateTime(today.year, today.month, today.day - i + 1);
      final taken = logs
          .where((l) =>
              l.status == MedicationStatus.taken &&
              !l.scheduledTime.isBefore(day) &&
              l.scheduledTime.isBefore(next))
          .length;
      final expected = expectedPerDay;
      final pct = expected == 0
          ? null
          : ((taken / expected) * 100).clamp(0, 100).toDouble();
      results.add(_DayAdherence(day: day, pct: pct, taken: taken));
    }
    return results;
  }

  // ---------- Build ----------

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.senior.name.isEmpty
              ? 'Your senior\u2019s habit'
              : '${widget.senior.name}\u2019s habit',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.deepSlateBlue,
              ),
        ),
        SizedBox(height: 6.h),
        Text(
          'How consistently medicines are being taken.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.deepSlateBlue.withValues(alpha: 0.6),
              ),
        ),
      ],
    );
  }

  Widget _buildRangeToggle() {
    return GlassCard(
      padding: EdgeInsets.all(4.w),
      radius: 22,
      child: Row(
        children: [
          _toggleChip(7, 'Last 7 days'),
          _toggleChip(30, 'Last 30 days'),
        ],
      ),
    );
  }

  Widget _toggleChip(int days, String label) {
    final selected = _days == days;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _days = days),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          padding: EdgeInsets.symmetric(vertical: 10.h),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.primaryBlue : Colors.transparent,
            borderRadius: BorderRadius.circular(12.r),
          ),
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: selected ? Colors.white : AppColors.deepSlateBlue,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ),
      ),
    );
  }

  Widget _buildChartSection(
    List<_DayAdherence> daily,
    List<Medication> meds,
    List<MedicationLog> logs,
  ) {
    final valid = daily.where((d) => d.pct != null).toList();
    final avg = valid.isEmpty
        ? 0.0
        : (valid.map((d) => d.pct!).reduce((a, b) => a + b) / valid.length);
    final totalTaken = logs.where((l) => l.status == MedicationStatus.taken).length;
    final totalSkipped =
        logs.where((l) => l.status == MedicationStatus.skipped).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSummaryRow(
          average: avg,
          taken: totalTaken,
          missed: totalSkipped,
        ),
        SizedBox(height: 20.h),
        _AdherenceChart(daily: daily),
        SizedBox(height: 20.h),
        _buildDayLegend(daily),
      ],
    );
  }

  Widget _buildSummaryRow({
    required double average,
    required int taken,
    required int missed,
  }) {
    return Row(
      children: [
        Expanded(
          child: _SummaryCard(
            icon: Icons.insights_rounded,
            color: _scoreColor(average),
            label: 'Average',
            value: '${average.round()}%',
          ),
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: _SummaryCard(
            icon: Icons.check_circle_rounded,
            color: AppColors.successGreen,
            label: 'Doses taken',
            value: '$taken',
          ),
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: _SummaryCard(
            icon: Icons.remove_circle_outline_rounded,
            color: AppColors.accentOrange,
            label: 'Skipped',
            value: '$missed',
          ),
        ),
      ],
    );
  }

  Widget _buildDayLegend(List<_DayAdherence> daily) {
    final recent = daily.length > 7
        ? daily.sublist(daily.length - 7)
        : daily;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Recent days',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.deepSlateBlue,
              ),
        ),
        SizedBox(height: 12.h),
        Row(
          children: [
            for (var i = 0; i < recent.length; i++) ...[
              Expanded(child: _DayChip(day: recent[i])),
              if (i != recent.length - 1) SizedBox(width: 6.w),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildNoMeds() {
    return Container(
      padding: EdgeInsets.all(24.w),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(24.r),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          Icon(
            Icons.medication_rounded,
            size: 40.sp,
            color: AppColors.primaryBlue.withValues(alpha: 0.5),
          ),
          SizedBox(height: 12.h),
          Text(
            'No medicines set up yet',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.deepSlateBlue,
                ),
          ),
          SizedBox(height: 6.h),
          Text(
            'Add medicines from the medication hub to start tracking '
            'adherence.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.deepSlateBlue.withValues(alpha: 0.7),
                  height: 1.4,
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildError() {
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: AppColors.urgentRed.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: AppColors.urgentRed.withValues(alpha: 0.3)),
      ),
      child: Text(
        'Could not load adherence data.',
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.urgentRed.withValues(alpha: 0.9),
            ),
      ),
    );
  }

  Widget _buildSkeleton() {
    return Column(
      children: [
        Container(
          height: 120.h,
          decoration: BoxDecoration(
            color: AppColors.cardSurface,
            borderRadius: BorderRadius.circular(24.r),
            border: Border.all(color: Colors.grey.shade200),
          ),
        ),
        SizedBox(height: 16.h),
        Container(
          height: 220.h,
          decoration: BoxDecoration(
            color: AppColors.cardSurface,
            borderRadius: BorderRadius.circular(24.r),
            border: Border.all(color: Colors.grey.shade200),
          ),
        ),
      ],
    );
  }

  Color _scoreColor(double v) => v >= 80
      ? AppColors.successGreen
      : v >= 50
          ? AppColors.accentOrange
          : AppColors.urgentRed;

  Widget _buildDecorations() {
    return GlassBackdrop();
  }
}

class _DayAdherence {
  const _DayAdherence({
    required this.day,
    required this.pct,
    required this.taken,
  });

  final DateTime day;
  final double? pct;
  final int taken;
}

class _AdherenceChart extends StatelessWidget {
  const _AdherenceChart({required this.daily});

  final List<_DayAdherence> daily;

  @override
  Widget build(BuildContext context) {
    final groups = <BarChartGroupData>[
      for (var i = 0; i < daily.length; i++)
        BarChartGroupData(
          x: i,
          barRods: [
            BarChartRodData(
              toY: daily[i].pct ?? 0,
              width: daily.length > 7 ? 5.w : 16.w,
              color: _rodColor(daily[i].pct),
              borderRadius: BorderRadius.circular(4.r),
            ),
          ],
        ),
    ];

    return Container(
      height: 240.h,
      padding: EdgeInsets.fromLTRB(8.w, 16.w, 16.w, 8.w),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(24.r),
        border: Border.all(color: Colors.grey.shade200, width: 1),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryBlue.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: BarChart(
        BarChartData(
          minY: 0,
          maxY: 110,
          alignment: BarChartAlignment.spaceAround,
          barGroups: groups,
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => AppColors.deepSlateBlue,
              tooltipRoundedRadius: 8,
              getTooltipItem: (group, _, rod, _) {
                final value = rod.toY.round();
                return BarTooltipItem(
                  value < 0 ? '—' : '$value%',
                  TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.sp,
                  ),
                );
              },
            ),
          ),
          gridData: FlGridData(
            drawVerticalLine: false,
            horizontalInterval: 25,
            getDrawingHorizontalLine: (value) => FlLine(
              color: Colors.grey.withValues(alpha: 0.12),
              strokeWidth: 1,
            ),
          ),
          borderData: FlBorderData(show: false),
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
                reservedSize: 34.w,
                interval: 50,
                getTitlesWidget: (value, meta) => SideTitleWidget(
                  meta: meta,
                  space: 6,
                  child: Text(
                    '${value.toInt()}',
                    style: TextStyle(
                      fontSize: 10.sp,
                      color: AppColors.deepSlateBlue.withValues(alpha: 0.5),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 26.h,
                interval: daily.length > 7 ? 5 : 1,
                getTitlesWidget: (value, meta) {
                  final index = value.toInt();
                  if (index < 0 || index >= daily.length) {
                    return const SizedBox.shrink();
                  }
                  if (daily.length > 7 && index % 5 != 0) {
                    return const SizedBox.shrink();
                  }
                  return SideTitleWidget(
                    meta: meta,
                    space: 6,
                    child: Text(
                      _dayLabel(daily[index].day),
                      style: TextStyle(
                        fontSize: 9.sp,
                        color: AppColors.deepSlateBlue.withValues(alpha: 0.55),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Color _rodColor(double? pct) {
    if (pct == null) return Colors.grey.withValues(alpha: 0.4);
    if (pct >= 80) return AppColors.successGreen;
    if (pct >= 50) return AppColors.accentOrange;
    return AppColors.urgentRed;
  }

  String _dayLabel(DateTime d) {
    const weekdays = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return '${weekdays[d.weekday - 1]} ${d.day}';
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: Colors.grey.shade200, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34.w,
            height: 34.w,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: 0.1),
            ),
            child: Icon(icon, size: 18.sp, color: color),
          ),
          SizedBox(height: 8.h),
          Text(
            value,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.deepSlateBlue,
                ),
          ),
          Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.deepSlateBlue.withValues(alpha: 0.55),
                ),
          ),
        ],
      ),
    );
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({required this.day});

  final _DayAdherence day;

  @override
  Widget build(BuildContext context) {
    final pct = day.pct;
    final color = pct == null
        ? Colors.grey.withValues(alpha: 0.5)
        : pct >= 80
            ? AppColors.successGreen
            : pct >= 50
                ? AppColors.accentOrange
                : AppColors.urgentRed;
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return Container(
      padding: EdgeInsets.symmetric(vertical: 8.h),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Column(
        children: [
          Text(
            weekdays[day.day.weekday - 1],
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.deepSlateBlue.withValues(alpha: 0.7),
                  fontWeight: FontWeight.w600,
                ),
          ),
          SizedBox(height: 2.h),
          Text(
            pct == null ? '—' : '${pct.round()}%',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: color == Colors.grey.withValues(alpha: 0.5)
                      ? AppColors.deepSlateBlue.withValues(alpha: 0.5)
                      : color,
                  fontWeight: FontWeight.w800,
                ),
          ),
        ],
      ),
    );
  }
}