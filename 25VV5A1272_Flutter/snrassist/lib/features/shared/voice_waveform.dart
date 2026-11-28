import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// A compact audio-waveform visualiser driven by playback position.
///
/// Bar heights are deterministic (seeded by [seed]) so the same recording
/// always looks the same.  While playback is mid-track, the unplayed bars
/// subtly breathe to keep the UI alive.
class VoiceWaveform extends StatefulWidget {
  const VoiceWaveform({
    super.key,
    this.positionMs = 0,
    this.durationMs = 0,
    this.color = const Color(0xFF1E5A96),
    this.seed = 0,
    this.barCount = 28,
    this.height = 36,
  });

  final int positionMs;
  final int durationMs;
  final Color color;
  final int seed;
  final int barCount;
  final double height;

  @override
  State<VoiceWaveform> createState() => _VoiceWaveformState();
}

class _VoiceWaveformState extends State<VoiceWaveform>
    with SingleTickerProviderStateMixin {
  late final AnimationController _breathCtl;
  late List<double> _heights;

  bool get _isPlaying {
    final dur = widget.durationMs;
    final pos = widget.positionMs;
    return dur > 0 && pos > 0 && pos < dur;
  }

  @override
  void initState() {
    super.initState();
    _heights = _generateHeights(widget.barCount, widget.seed);
    _breathCtl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
      lowerBound: 0,
      upperBound: 1,
    );
    _syncBreath();
  }

  @override
  void didUpdateWidget(covariant VoiceWaveform oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.seed != widget.seed ||
        oldWidget.barCount != widget.barCount) {
      _heights = _generateHeights(widget.barCount, widget.seed);
    }
    _syncBreath();
  }

  void _syncBreath() {
    if (_isPlaying) {
      if (!_breathCtl.isAnimating) {
        _breathCtl.repeat(reverse: true);
      }
    } else {
      _breathCtl
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _breathCtl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dur = widget.durationMs > 0 ? widget.durationMs : 1;
    final progress = (widget.positionMs / dur).clamp(0.0, 1.0);
    final played = (progress * widget.barCount).floor();
    final partial = (progress * widget.barCount) - played;

    return SizedBox(
      height: widget.height.h,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(widget.barCount, (i) {
          final base = _heights[i];
          return Expanded(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: AnimatedBuilder(
                animation: _breathCtl,
                builder: (context, _) {
                  final breathScale = 0.72 + _breathCtl.value * 0.28;
                  final h = i < played
                      ? base
                      : base * (i == played ? 1.0 : breathScale);
                  final isPlayed = i < played;
                  final isPartial = i == played && partial > 0;
                  final alpha = isPlayed
                      ? 1.0
                      : isPartial
                          ? 0.18 + partial * 0.62
                          : 0.16;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 140),
                    curve: Curves.easeOut,
                    height: (h * widget.height).h,
                    margin: EdgeInsets.symmetric(horizontal: 0.8.w),
                    decoration: BoxDecoration(
                      color: widget.color.withValues(alpha: alpha),
                      borderRadius: BorderRadius.circular(1.6.r),
                    ),
                  );
                },
              ),
            ),
          );
        }),
      ),
    );
  }
}

List<double> _generateHeights(int count, int seed) {
  final rng = Random(seed);
  return List.generate(count, (_) => 0.18 + rng.nextDouble() * 0.82);
}