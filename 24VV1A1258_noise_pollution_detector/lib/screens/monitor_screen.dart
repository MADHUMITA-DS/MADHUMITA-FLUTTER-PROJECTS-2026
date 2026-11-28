import 'dart:async';

import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../models/noise_measurement.dart';
import '../repositories/measurement_repository.dart';
import '../services/location_service.dart';
import '../services/noise_service.dart';
import '../services/permission_service.dart';
import '../services/settings_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/noise_classifier.dart';
import '../widgets/animated_noise_gauge.dart';
import '../widgets/audio_waveform_visualizer.dart';
import '../widgets/noise_status_badge.dart';
import 'settings_screen.dart';

class MonitorScreen extends StatefulWidget {
  const MonitorScreen({super.key});

  @override
  State<MonitorScreen> createState() => _MonitorScreenState();
}

class _MonitorScreenState extends State<MonitorScreen>
    with WidgetsBindingObserver {
  static const _uuid = Uuid();

  StreamSubscription<double>? _readingSubscription;
  Timer? _saveTimer;
  Timer? _durationTimer;

  bool isMonitoring = false;
  bool isStarting = false;
  double latestDecibel = 0.0;
  int monitoringDurationSeconds = 0;
  int savedCount = 0;
  String errorMessage = '';

  double? _latitude;
  double? _longitude;
  String? _locationLabel;

  NoiseService get _noiseService => NoiseService.instance;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopTimers();
    _readingSubscription?.cancel();
    unawaited(_noiseService.stop());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused && isMonitoring) {
      unawaited(stopMonitoring());
    }
  }

  void _stopTimers() {
    _saveTimer?.cancel();
    _durationTimer?.cancel();
    _saveTimer = null;
    _durationTimer = null;
  }

  Future<void> _prepareLocation() async {
    if (!SettingsService.instance.locationTaggingEnabled) return;

    final position = await LocationService.instance.getCurrentPosition();
    if (!mounted || position == null) return;

    setState(() {
      _latitude = position.latitude;
      _longitude = position.longitude;
      _locationLabel = LocationService.formatLabel(
        position.latitude,
        position.longitude,
      );
    });
  }

  Future<bool> _ensureMicrophonePermission() async {
    final alreadyGranted = await PermissionService.instance
        .isMicrophoneGranted();
    if (alreadyGranted) return true;
    if (!mounted) return false;

    final shouldRequest = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.darkSurface,
        title: const Text(
          'Microphone access',
          style: TextStyle(color: AppColors.textPrimaryDark),
        ),
        content: const Text(
          'NoiseGuard needs your microphone to measure live noise levels. '
          'Audio is analysed on this device and is never recorded or uploaded.',
          style: TextStyle(color: AppColors.textSecondaryDark),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('NOT NOW'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('CONTINUE'),
          ),
        ],
      ),
    );

    if (shouldRequest != true) return false;

    final granted = await PermissionService.instance.requestMicrophone();
    if (granted) return true;
    if (!mounted) return false;

    final openSettings = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.darkSurface,
        title: const Text(
          'Microphone blocked',
          style: TextStyle(color: AppColors.textPrimaryDark),
        ),
        content: const Text(
          'Microphone permission was denied. Open the app settings and allow '
          'Microphone to start monitoring.',
          style: TextStyle(color: AppColors.textSecondaryDark),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('CANCEL'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('OPEN SETTINGS'),
          ),
        ],
      ),
    );

    if (openSettings == true) {
      await PermissionService.instance.openSettings();
    }
    return false;
  }

  Future<void> startMonitoring() async {
    if (isMonitoring || isStarting) return;

    setState(() {
      isStarting = true;
      errorMessage = '';
    });

    final hasMicrophone = await _ensureMicrophonePermission();
    if (!hasMicrophone) {
      if (!mounted) return;
      setState(() {
        isStarting = false;
        errorMessage =
            'Microphone permission is required to measure noise levels.';
      });
      return;
    }

    try {
      await _noiseService.start();

      _readingSubscription?.cancel();
      _readingSubscription = _noiseService.readings.listen(
        (decibel) {
          if (!mounted) return;
          setState(() {
            latestDecibel = decibel;
          });
        },
        onError: (Object error) {
          if (!mounted) return;
          setState(() {
            errorMessage = error.toString();
          });
          unawaited(stopMonitoring());
        },
      );

      _stopTimers();
      monitoringDurationSeconds = 0;
      savedCount = 0;

      _durationTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() => monitoringDurationSeconds++);
      });

      if (SettingsService.instance.autoSaveEnabled) {
        _saveTimer = Timer.periodic(const Duration(seconds: 5), (_) {
          unawaited(_saveCurrentReading(sampleDuration: 5));
        });
      }

      unawaited(_prepareLocation());

      if (!mounted) return;
      setState(() {
        isMonitoring = true;
        isStarting = false;
        errorMessage = '';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        isStarting = false;
        isMonitoring = false;
        errorMessage = error.toString().replaceFirst(
          'NoiseServiceException: ',
          '',
        );
      });
    }
  }

  Future<void> stopMonitoring() async {
    _stopTimers();
    await _noiseService.stop();
    await _readingSubscription?.cancel();
    _readingSubscription = null;

    if (!mounted) return;
    setState(() {
      isMonitoring = false;
      isStarting = false;
    });

    if (savedCount > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Monitoring stopped. $savedCount sample(s) saved locally.',
          ),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  Future<void> _saveCurrentReading({int sampleDuration = 5}) async {
    if (latestDecibel <= 0) return;

    final level = NoiseClassifier.classify(latestDecibel);
    final measurement = NoiseMeasurement(
      clientId: _uuid.v4(),
      decibel: double.parse(latestDecibel.toStringAsFixed(1)),
      noiseLevel: level,
      timestamp: DateTime.now().toIso8601String(),
      duration: sampleDuration,
      latitude: _latitude,
      longitude: _longitude,
      locationName: _locationLabel,
      synced: false,
    );

    try {
      await MeasurementRepository.instance.addMeasurement(measurement);
      if (!mounted) return;
      setState(() => savedCount++);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        errorMessage = 'Could not save the reading locally: $error';
      });
    }
  }

  String _formatDuration(int totalSeconds) {
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final displayDb = isMonitoring
        ? latestDecibel
        : (latestDecibel > 0 ? latestDecibel : 30.0);
    final noiseLevel = isMonitoring || latestDecibel > 0
        ? NoiseClassifier.classify(displayDb)
        : 'Ready';

    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      appBar: AppBar(
        title: const Text('Live Acoustic Monitor'),
        actions: [
          IconButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
            icon: const Icon(Icons.tune_rounded),
            tooltip: 'Monitor settings',
          ),
          if (isMonitoring)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.error.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: AppColors.error,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'LIVE ${_formatDuration(monitoringDurationSeconds)}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AppColors.error,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  NoiseStatusBadge(
                    status: isMonitoring ? noiseLevel : 'MONITORING PAUSED',
                    decibel: isMonitoring ? displayDb : null,
                  ),
                  const SizedBox(height: 28),
                  AnimatedNoiseGauge(
                    decibel: displayDb,
                    status: noiseLevel,
                    isMonitoring: isMonitoring,
                    size: 240,
                  ),
                  const SizedBox(height: 24),
                  AudioWaveformVisualizer(
                    isMonitoring: isMonitoring,
                    decibel: displayDb,
                    height: 48,
                    barCount: 22,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    isMonitoring
                        ? (_locationLabel == null
                              ? 'Listening to environmental audio...'
                              : 'Listening at $_locationLabel')
                        : 'Tap the button below to start monitoring.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondaryDark,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      _infoChip(
                        icon: Icons.save_rounded,
                        label: SettingsService.instance.autoSaveEnabled
                            ? 'Auto-save every 5s'
                            : 'Auto-save off',
                      ),
                      _infoChip(
                        icon: Icons.offline_bolt_rounded,
                        label: '$savedCount saved this session',
                      ),
                      if (_locationLabel != null)
                        _infoChip(
                          icon: Icons.location_on_rounded,
                          label: _locationLabel!,
                        ),
                    ],
                  ),
                  if (errorMessage.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.error.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(
                          AppTheme.radiusSmall + 4,
                        ),
                        border: Border.all(
                          color: AppColors.error.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Text(
                        errorMessage,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.error,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 32),
                  SizedBox(
                    width: 260,
                    height: 58,
                    child: ElevatedButton(
                      onPressed: isStarting
                          ? null
                          : (isMonitoring ? stopMonitoring : startMonitoring),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isMonitoring
                            ? AppColors.error
                            : AppColors.primary,
                        shadowColor:
                            (isMonitoring ? AppColors.error : AppColors.primary)
                                .withValues(alpha: 0.5),
                        elevation: 6,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            AppTheme.radiusLarge,
                          ),
                        ),
                      ),
                      child: isStarting
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  isMonitoring
                                      ? Icons.stop_rounded
                                      : Icons.play_arrow_rounded,
                                  size: 26,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  isMonitoring
                                      ? 'STOP MONITORING'
                                      : 'START MONITORING',
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Readings are stored locally first and synced to MySQL when the server is reachable.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondaryDark,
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

  Widget _infoChip({required IconData icon, required String label}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.darkSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.darkBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.primaryLight),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondaryDark,
            ),
          ),
        ],
      ),
    );
  }
}
