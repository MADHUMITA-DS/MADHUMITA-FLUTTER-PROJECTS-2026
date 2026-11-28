import 'dart:async';
import 'package:flutter/material.dart';
import '../services/radiation_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/animated_noise_gauge.dart';
import '../widgets/audio_waveform_visualizer.dart';
import '../widgets/noise_status_card.dart';
import '../widgets/statistic_card.dart';

class RadiationScreen extends StatefulWidget {
  const RadiationScreen({super.key});

  @override
  State<RadiationScreen> createState() => _RadiationScreenState();
}

class _RadiationScreenState extends State<RadiationScreen> {
  final RadiationService _radiationService = RadiationService.instance;
  StreamSubscription<RadiationReading>? _sub;

  bool _isMonitoring = false;
  double _uSv = 0.142;
  int _cpm = 17;
  double _dose = 0.0034;
  String _status = 'SAFE';
  int _seconds = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (_radiationService.isRunning) {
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
    _sub = _radiationService.readings.listen((r) {
      if (!mounted) return;
      setState(() {
        _uSv = r.uSvPerHour;
        _cpm = r.countsPerMin;
        _dose = r.cumulativeDoseMsv;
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
      _radiationService.stop();
      _sub?.cancel();
      _timer?.cancel();
      setState(() => _isMonitoring = false);
    } else {
      _radiationService.start();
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
    final primaryColor = AppColors.radiationMain;
    final statusColor = AppColors.getRadiationColor(_uSv);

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
                  // Title and Threshold Tag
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
                                child: Icon(Icons.radar_rounded,
                                    color: primaryColor, size: 20),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                'Radiation Monitoring',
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
                            'ICRP Verified Dosimetric Environmental Telemetry',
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

                  // Main Radiation Gauge Card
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
                          decibel: _uSv,
                          status: _status,
                          isMonitoring: _isMonitoring,
                          unit: 'µSv/h',
                          minScale: 0.0,
                          maxScale: 3.0,
                          icon: Icons.radar_rounded,
                          customAccentColor: primaryColor,
                          size: 220,
                        ),
                        const SizedBox(height: 18),
                        AudioWaveformVisualizer(
                          isMonitoring: _isMonitoring,
                          decibel: (_uSv * 40.0).clamp(30.0, 110.0),
                          customColor: primaryColor,
                          height: 44,
                          barCount: 26,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _isMonitoring
                              ? 'Scintillation Stream • Session: ${_formatDuration(_seconds)} • Activity: $_cpm CPM'
                              : 'Radiation monitoring paused. Tap Start Monitoring.',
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

                  // Radiation Statistics Cards Grid
                  Row(
                    children: [
                      Expanded(
                        child: StatisticCard(
                          title: 'Counts / Minute',
                          value: '$_cpm CPM',
                          icon: Icons.bolt_rounded,
                          color: primaryColor,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: StatisticCard(
                          title: 'Average Dose Rate',
                          value:
                              '${_radiationService.averageUsv.toStringAsFixed(3)} µSv/h',
                          icon: Icons.show_chart_rounded,
                          color: AppColors.peach,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: StatisticCard(
                          title: 'Cumulative Exposure',
                          value: '${_dose.toStringAsFixed(4)} mSv',
                          icon: Icons.shield_outlined,
                          color: AppColors.statusSafe,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: StatisticCard(
                          title: 'Safety Evaluation',
                          value: _uSv < 0.30
                              ? 'Background'
                              : (_uSv < 1.0 ? 'Elevated' : 'Action Req'),
                          icon: Icons.health_and_safety_rounded,
                          color: statusColor,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // Radiation Health & Threshold Card
                  NoiseStatusCard(
                    decibel: _uSv,
                    customTitle: 'Radiation Status: $_status',
                    customDescription: _uSv < 0.30
                        ? 'Natural background radiation level. Standard for typical terrestrial environments.'
                        : (_uSv < 1.0
                            ? 'Slightly elevated ambient radiation. Permissible for general short-term public exposure.'
                            : 'High dosimetric alert! Check proximity to high-energy sources or industrial testing areas.'),
                    customIcon: Icons.security_rounded,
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
                            ? 'STOP DOSIMETER'
                            : 'START DOSIMETER',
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

