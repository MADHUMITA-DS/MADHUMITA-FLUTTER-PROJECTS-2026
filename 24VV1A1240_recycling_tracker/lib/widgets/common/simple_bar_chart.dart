import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import 'animations.dart';

/// One bar of the [SimpleBarChart].
class BarChartEntry {
  final String label;
  final double value;
  final Color color;

  const BarChartEntry({
    required this.label,
    required this.value,
    required this.color,
  });
}

/// A very small bar chart drawn with normal Flutter widgets
/// (no chart package is used).
///
/// It shows vertical bars, which works nicely for the
/// "waste per category" numbers on the reports screen.
class SimpleBarChart extends StatelessWidget {
  final List<BarChartEntry> entries;
  final double height;
  final String valueSuffix;

  const SimpleBarChart({
    super.key,
    required this.entries,
    this.height = 170,
    this.valueSuffix = ' kg',
  });

  @override
  Widget build(BuildContext context) {
    final visible = entries.where((e) => e.value > 0).toList();
    if (visible.isEmpty) return const SizedBox.shrink();

    final maxValue = visible
        .map((e) => e.value)
        .reduce((a, b) => a > b ? a : b);

    // Room for the value text, the bar itself and the two line label.
    const labelSpace = 40.0;
    final barSpace = height - 26 - labelSpace;

    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < visible.length; i++)
            Expanded(
              child: _AnimatedBar(
                // Each bar grows a moment after the previous one.
                delay: AppMotion.staggerStep * (i > 6 ? 6 : i),
                height: (visible[i].value / maxValue) * barSpace + 6,
                color: visible[i].color,
                valueLabel:
                    '${visible[i].value.toStringAsFixed(1)}$valueSuffix',
                label: visible[i].label,
                labelSpace: labelSpace,
              ),
            ),
        ],
      ),
    );
  }
}

/// A single bar that grows out of the baseline when the chart appears.
class _AnimatedBar extends StatelessWidget {
  final double height;
  final Color color;
  final String valueLabel;
  final String label;
  final double labelSpace;
  final Duration delay;

  const _AnimatedBar({
    required this.height,
    required this.color,
    required this.valueLabel,
    required this.label,
    required this.labelSpace,
    required this.delay,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: FadeSlideIn(
        delay: delay,
        offset: const Offset(0, 0.1),
        scaleFrom: 1,
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0, end: height),
          duration: AppMotion.slow,
          curve: AppMotion.enter,
          builder: (context, value, child) => Column(
            mainAxisAlignment: MainAxisAlignment.end,
            mainAxisSize: MainAxisSize.max,
            children: [
              // The value label shrinks instead of pushing the bar out.
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    valueLabel,
                    maxLines: 1,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textDark,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Container(
                height: value,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(8),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: labelSpace - 6,
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppTheme.textGrey,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Big number + small label, used inside summary cards.
class StatTile extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;
  final Color color;

  const StatTile({
    super.key,
    required this.value,
    required this.label,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppTheme.smallRadius),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: color.withValues(alpha: 0.18),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CountUpText(
                  value,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textDark,
                  ),
                ),
                Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textGrey,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
