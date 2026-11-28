import 'dart:async';
import 'package:flutter/material.dart';
import '../services/vibration_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/animated_noise_gauge.dart';
import '../widgets/audio_waveform_visualizer.dart';
import '../widgets/noise_status_card.dart';
import '../widgets/statistic_card.dart';

class VibrationScreen extends StatefulWidget {
  const VibrationScreen({super.key});

  @override
  State<VibrationScreen> createState() => _VibrationScreenState();
}

class _VibrationScreenState extends State<VibrationScreen> {
  final VibrationService _vibrationService = VibrationService.instance;
  StreamSubscription<VibrationReading>? _sub;

  bool _isMonitoring = false;
  double _velocity = 1.25;
  double _accel = 0.080;
  String _status = 'GOOD';
  int _seconds = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (_vibrationService.isRunning) {
      _startLocalListening();
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    _timer?.cancel();
    super.dispose();
  }

  void _startLocalListening() {
    _isMonitoring = true;
    _sub?.cancel();
    _sub = _vibrationService.readings.listen((r) {
      if (!mounted) return;
      setState(() {
        _velocity = r.velocityMmPerSec;
        _accel = r.accelerationG;
        _status = r.status;
      });
    });

    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _seconds++);
    });
  }

  void _toggleMonitoring() {
    if (_isMonitoring) {
      _vibrationService.stop();
      _sub?.cancel();
      _timer?.cancel();
      setState(() => _isMonitoring = false);
    } else {
      _vibrationService.start();
      _seconds = 0;
      _startLocalListening();
    }
  }

  String _formatDuration(int sec) {
    final m = (sec ~/ 60).toString().padLeft(2, '0');
    final s = (sec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = AppColors.vibrationMain;
    final statusColor = AppColors.getVibrationColor(_velocity);

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.warmIvory,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 800),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Screen Title & Subtitle
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: primaryColor.withValues(alpha: 0.12),
                                  borderRadius:
                                      BorderRadius.circular(AppTheme.radiusSmall),
                                ),
                                child: Icon(Icons.vibration_rounded,
                                    color: primaryColor, size: 20),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                'Vibration Monitoring',
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                  color: isDark
                                      ? AppColors.textPrimaryDark
                                      : AppColors.deepEspresso,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'ISO 10816 Mechanical & Environmental Seismics',
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark
                                  ? AppColors.textSecondaryDark
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.12),
                          borderRadius:
                              BorderRadius.circular(AppTheme.radiusPill),
                          border: Border.all(
                            color: statusColor.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Text(
                          _status,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: statusColor,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 28),

                  // Main Vibration Gauge Card
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.darkSurface : AppColors.whiteCard,
                      borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
                      border: Border.all(
                        color: primaryColor.withValues(alpha: 0.3),
                        width: 1.4,
                      ),
                      boxShadow: isDark ? [] : AppColors.cardShadow,
                    ),
                    child: Column(
                      children: [
                        AnimatedNoiseGauge(
                          decibel: _velocity,
                          status: _status,
                          isMonitoring: _isMonitoring,
                          unit: 'mm/s Peak',
                          minScale: 0.0,
                          maxScale: 10.0,
                          icon: Icons.vibration_rounded,
                          customAccentColor: primaryColor,
                          size: 220,
                        ),
                        const SizedBox(height: 18),
                        AudioWaveformVisualizer(
                          isMonitoring: _isMonitoring,
                          decibel: _velocity * 10.0,
                          customColor: primaryColor,
                          height: 44,
                          barCount: 26,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _isMonitoring
                              ? 'Active Seismic Waveform • Session: ${_formatDuration(_seconds)} • Acceleration: ${_accel.toStringAsFixed(3)} g'
                              : 'Vibration monitoring paused. Tap Start Monitoring.',
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark
                                ? AppColors.textSecondaryDark
                                : AppColors.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Vibration Stats Cards Grid
                  Row(
                    children: [
                      Expanded(
                        child: StatisticCard(
                          title: 'Average Velocity',
                          value:
                              '${_vibrationService.averageVelocity.toStringAsFixed(2)} mm/s',
                          icon: Icons.speed_rounded,
                          color: primaryColor,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: StatisticCard(
                          title: 'Peak Surge',
                          value:
                              '${_vibrationService.maxVelocity.toStringAsFixed(2)} mm/s',
                          icon: Icons.trending_up_rounded,
                          color: AppColors.statusModerate,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: StatisticCard(
                          title: 'Acceleration',
                          value: '${_accel.toStringAsFixed(3)} g',
                          icon: Icons.waves_rounded,
                          color: primaryColor,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: StatisticCard(
                          title: 'ISO Category',
                          value: _status == 'GOOD'
                              ? 'Class A'
                              : (_status == 'ACCEPTABLE' ? 'Class B' : 'Class C/D'),
                          icon: Icons.verified_rounded,
                          color: statusColor,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // Health & Advice Card
                  NoiseStatusCard(
                    decibel: _velocity,
                    customTitle: 'Vibration Level: $_status',
                    customDescription: _velocity < 1.8
                        ? 'Optimal structural and equipment health. No noticeable oscillatory stress.'
                        : (_velocity < 4.5
                            ? 'Acceptable vibration levels. Safe for standard continuous machinery operation.'
                            : 'Elevated seismic and mechanical vibration. Inspect mounts and foundations.'),
                    customIcon: Icons.precision_manufacturing_rounded,
                    customColor: primaryColor,
                  ),

                  const SizedBox(height: 28),

                  // Start / Stop Toggle Button
                  SizedBox(
                    width: 280,
                    height: 54,
                    child: ElevatedButton.icon(
                      onPressed: _toggleMonitoring,
                      icon: Icon(
                        _isMonitoring
                            ? Icons.stop_rounded
                            : Icons.play_arrow_rounded,
                        size: 24,
                      ),
                      label: Text(
                        _isMonitoring
                            ? 'STOP VIBRATION MONITOR'
                            : 'START VIBRATION MONITOR',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _isMonitoring
                            ? AppColors.statusHigh
                            : primaryColor,
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppTheme.radiusLarge),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

