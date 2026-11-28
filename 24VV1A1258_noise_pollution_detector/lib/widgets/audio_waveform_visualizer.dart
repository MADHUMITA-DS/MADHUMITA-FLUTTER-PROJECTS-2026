import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class AudioWaveformVisualizer extends StatefulWidget {
  final bool isMonitoring;
  final double decibel;
  final int barCount;
  final double height;
  final Color? customColor;

  const AudioWaveformVisualizer({
    super.key,
    required this.isMonitoring,
    required this.decibel,
    this.barCount = 16,
    this.height = 40,
    this.customColor,
  });

  @override
  State<AudioWaveformVisualizer> createState() =>
      _AudioWaveformVisualizerState();
}

class _AudioWaveformVisualizerState extends State<AudioWaveformVisualizer>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final math.Random _random = math.Random();

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    if (widget.isMonitoring) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(AudioWaveformVisualizer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isMonitoring && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.isMonitoring && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = widget.customColor ?? AppColors.getNoiseColor(widget.decibel);
    final intensity = widget.isMonitoring
        ? ((widget.decibel - 30.0) / 90.0).clamp(0.20, 1.0)
        : 0.08;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return SizedBox(
          height: widget.height,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: List.generate(widget.barCount, (index) {
              final sinValue = widget.isMonitoring
                  ? math.sin(_controller.value * math.pi * 2 + (index * 0.4))
                  : 0.0;
              final randomNoise = widget.isMonitoring
                  ? (_random.nextDouble() * 0.3)
                  : 0.0;
              final factor = (0.2 + (sinValue.abs() * 0.5) + randomNoise).clamp(
                0.08,
                1.0,
              );

              final barHeight = widget.isMonitoring
                  ? widget.height * factor * intensity
                  : widget.height * 0.12;

              return AnimatedContainer(
                duration: const Duration(milliseconds: 100),
                width: 4,
                margin: const EdgeInsets.symmetric(horizontal: 2.5),
                height: math.max(barHeight, 4.0),
                decoration: BoxDecoration(
                  color: widget.isMonitoring
                      ? color.withValues(alpha: 0.45 + (factor * 0.55))
                      : (isDark
                          ? AppColors.darkBorder.withValues(alpha: 0.4)
                          : AppColors.lightPeach),
                  borderRadius: BorderRadius.circular(4),
                ),
              );
            }),
          ),
        );
      },
    );
  }
}
