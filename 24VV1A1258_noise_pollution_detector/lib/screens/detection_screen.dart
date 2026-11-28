import 'dart:async';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../models/noise_measurement.dart';
import '../repositories/measurement_repository.dart';
import '../services/noise_service.dart';
import '../services/permission_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/noise_classifier.dart';
import '../widgets/animated_noise_gauge.dart';
import '../widgets/audio_waveform_visualizer.dart';
import '../widgets/noise_status_badge.dart';

/// Standalone Detection Screen for real-time acoustic monitoring
class DetectionScreen extends StatefulWidget {
  const DetectionScreen({super.key});

  @override
  State<DetectionScreen> createState() => _DetectionScreenState();
}

class _DetectionScreenState extends State<DetectionScreen> {
  static const _uuid = Uuid();
  final NoiseService _noiseService = NoiseService.instance;

  StreamSubscription<double>? _subscription;
  Timer? _saveTimer;
  Timer? _elapsedTimer;

  bool _isDetecting = false;
  double _currentDecibel = 0.0;
  int _elapsedSeconds = 0;
  int _savedCount = 0;
  String? _errorMessage;

  @override
  void dispose() {
    _stopTimers();
    _subscription?.cancel();
    unawaited(_noiseService.stop());
    super.dispose();
  }

  void _stopTimers() {
    _saveTimer?.cancel();
    _elapsedTimer?.cancel();
    _saveTimer = null;
    _elapsedTimer = null;
  }

  Future<void> _startDetection() async {
    final granted = await PermissionService.instance.requestMicrophone();
    if (!granted) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Microphone permission is required for noise detection.';
      });
      return;
    }

    try {
      await _noiseService.start();

      _subscription?.cancel();
      _subscription = _noiseService.readings.listen((db) {
        if (!mounted) return;
        setState(() => _currentDecibel = db);
      });

      _stopTimers();
      _elapsedSeconds = 0;
      _savedCount = 0;

      _elapsedTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() => _elapsedSeconds++);
      });

      _saveTimer = Timer.periodic(const Duration(seconds: 5), (_) async {
        if (_currentDecibel <= 0) return;
        final measurement = NoiseMeasurement(
          clientId: _uuid.v4(),
          decibel: _currentDecibel,
          noiseLevel: NoiseClassifier.classify(_currentDecibel),
          timestamp: DateTime.now().toIso8601String(),
          duration: 5,
        );
        await MeasurementRepository.instance.addMeasurement(measurement);
        if (mounted) setState(() => _savedCount++);
      });

      if (!mounted) return;
      setState(() {
        _isDetecting = true;
        _errorMessage = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Unable to access microphone: $e';
        _isDetecting = false;
      });
    }
  }

  Future<void> _stopDetection() async {
    _stopTimers();
    await _noiseService.stop();
    await _subscription?.cancel();
    _subscription = null;

    if (!mounted) return;
    setState(() => _isDetecting = false);
  }

  String _formatTime(int sec) {
    final m = (sec ~/ 60).toString().padLeft(2, '0');
    final s = (sec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final displayDb = _isDetecting ? _currentDecibel : 30.0;
    final level = NoiseClassifier.classify(displayDb);

    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      appBar: AppBar(
        title: const Text('Noise Detection'),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  NoiseStatusBadge(
                    status: _isDetecting ? level : 'IDLE',
                    decibel: _isDetecting ? displayDb : null,
                  ),
                  const SizedBox(height: 24),

                  AnimatedNoiseGauge(
                    decibel: displayDb,
                    status: level,
                    isMonitoring: _isDetecting,
                    size: 230,
                  ),
                  const SizedBox(height: 20),

                  AudioWaveformVisualizer(
                    isMonitoring: _isDetecting,
                    decibel: displayDb,
                    height: 48,
                    barCount: 22,
                  ),
                  const SizedBox(height: 16),

                  if (_isDetecting)
                    Text(
                      'Detecting live acoustic levels • Duration: ${_formatTime(_elapsedSeconds)}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondaryDark,
                      ),
                    ),

                  if (_savedCount > 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        '$_savedCount samples recorded to local database',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.success,
                        ),
                      ),
                    ),

                  if (_errorMessage != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: Text(
                        _errorMessage!,
                        style: const TextStyle(color: AppColors.error),
                        textAlign: TextAlign.center,
                      ),
                    ),

                  const SizedBox(height: 32),

                  SizedBox(
                    width: 250,
                    height: 56,
                    child: ElevatedButton.icon(
                      onPressed: _isDetecting ? _stopDetection : _startDetection,
                      icon: Icon(
                        _isDetecting ? Icons.stop_rounded : Icons.play_arrow_rounded,
                        size: 24,
                      ),
                      label: Text(
                        _isDetecting ? 'STOP DETECTION' : 'START DETECTION',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            _isDetecting ? AppColors.error : AppColors.primary,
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
