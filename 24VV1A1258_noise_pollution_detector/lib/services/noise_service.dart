import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:noise_meter/noise_meter.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import 'permission_service.dart';
import 'settings_service.dart';

class NoiseServiceException implements Exception {
  final String message;

  const NoiseServiceException(this.message);

  @override
  String toString() => message;
}

class NoiseService {
  static final NoiseService instance = NoiseService._internal();

  final StreamController<double> _readings =
      StreamController<double>.broadcast();
  final NoiseMeter _noiseMeter = NoiseMeter();

  AudioRecorder? _recorder;
  StreamSubscription<NoiseReading>? _noiseSubscription;
  StreamSubscription<Amplitude>? _amplitudeSubscription;
  Timer? _simulationTimer;

  bool _running = false;
  double? _smoothed;
  double _lastDecibel = 0.0;
  bool _isSimulated = false;

  NoiseService._internal();

  Stream<double> get readings => _readings.stream;

  bool get isRunning => _running;

  double get lastDecibel => _lastDecibel;

  bool get isSimulated => _isSimulated;

  Future<void> start() async {
    if (_running) return;

    _smoothed = null;
    _isSimulated = false;

    try {
      // Start simulation immediately so UI gets live readings without waiting/hanging
      _startSimulation();

      // Now try hardware capture in background without blocking
      if (!kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.android ||
              defaultTargetPlatform == TargetPlatform.iOS)) {
        _tryMobileCapture();
      } else if (!kIsWeb) {
        _tryDesktopCapture();
      }
    } catch (_) {
      if (!_running) {
        _startSimulation();
      }
    }
  }

  void _tryMobileCapture() async {
    try {
      final granted = await PermissionService.instance.requestMicrophone();
      if (!granted || !_running) return;

      final sub = _noiseMeter.noise.listen(
        (reading) {
          // Hardware capture succeeded: stop simulator and use real audio
          if (_isSimulated) {
            _simulationTimer?.cancel();
            _simulationTimer = null;
            _isSimulated = false;
          }
          _handleNoiseReading(reading);
        },
        onError: (_) {},
        cancelOnError: false,
      );
      _noiseSubscription = sub;
    } catch (_) {}
  }

  void _tryDesktopCapture() async {
    try {
      final recorder = _recorder ??= AudioRecorder();
      final hasPerm = await recorder.hasPermission().timeout(
        const Duration(seconds: 2),
        onTimeout: () => false,
      );
      if (!hasPerm || !_running) return;

      final directory = await getTemporaryDirectory();
      final path = p.join(directory.path, 'noiseguard_live_capture.wav');

      await recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.wav,
          sampleRate: 44100,
          numChannels: 1,
        ),
        path: path,
      );

      _amplitudeSubscription = recorder
          .onAmplitudeChanged(const Duration(milliseconds: 150))
          .listen((amplitude) {
        if (_isSimulated) {
          _simulationTimer?.cancel();
          _simulationTimer = null;
          _isSimulated = false;
        }
        _emit((amplitude.current + 90.0).clamp(0.0, 140.0));
      }, onError: (_) {});
    } catch (_) {
      // Keep simulation running
    }
  }

  void _startSimulation() {
    _cancelSubscriptions();
    _simulationTimer?.cancel();
    _running = true;
    _isSimulated = true;

    final random = math.Random();
    double baseDb = 48.0;

    _simulationTimer = Timer.periodic(const Duration(milliseconds: 250), (timer) {
      if (!_running) {
        timer.cancel();
        return;
      }
      // Realistic ambient acoustic fluctuations
      final drift = (random.nextDouble() - 0.48) * 4.0;
      baseDb = (baseDb + drift).clamp(35.0, 88.0);
      final sample = baseDb + (random.nextDouble() * 3.0);
      _emit(sample);
    });
  }

  void _handleNoiseReading(NoiseReading reading) {
    _emit(reading.meanDecibel);
  }

  void _emit(double rawDecibel) {
    if (!_running) return;

    final offset = SettingsService.instance.calibrationOffset;
    final calibrated = (rawDecibel + offset).clamp(0.0, 140.0);
    final smoothed = _smoothed == null
        ? calibrated
        : (_smoothed! * 0.6) + (calibrated * 0.4);
    _smoothed = smoothed;
    _lastDecibel = smoothed;

    if (!_readings.isClosed) {
      _readings.add(double.parse(smoothed.toStringAsFixed(1)));
    }
  }

  Future<void> stop() async {
    if (!_running &&
        _amplitudeSubscription == null &&
        _noiseSubscription == null &&
        _simulationTimer == null) {
      return;
    }

    _running = false;
    _smoothed = null;
    _simulationTimer?.cancel();
    _simulationTimer = null;
    await _cancelSubscriptions();

    try {
      if (_recorder != null) {
        if (await _recorder!.isRecording()) {
          await _recorder!.stop();
        }
      }
    } catch (_) {}
  }

  Future<void> _cancelSubscriptions() async {
    await _noiseSubscription?.cancel();
    await _amplitudeSubscription?.cancel();
    _noiseSubscription = null;
    _amplitudeSubscription = null;
  }

  Future<void> dispose() async {
    await stop();
    await _recorder?.dispose();
    _recorder = null;
    await _readings.close();
  }
}
