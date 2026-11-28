import 'dart:async';
import 'dart:math' as math;

class VibrationReading {
  final double velocityMmPerSec; // mm/s
  final double accelerationG; // g
  final String status;
  final DateTime timestamp;

  const VibrationReading({
    required this.velocityMmPerSec,
    required this.accelerationG,
    required this.status,
    required this.timestamp,
  });
}

class VibrationService {
  static final VibrationService instance = VibrationService._internal();

  final StreamController<VibrationReading> _readings =
      StreamController<VibrationReading>.broadcast();
  Timer? _ticker;
  bool _running = false;

  double _lastVelocity = 1.2;
  double _minVelocity = 1.2;
  double _maxVelocity = 1.2;
  double _sumVelocity = 1.2;
  int _sampleCount = 1;

  final List<double> _historyWave = List.filled(30, 1.2, growable: true);

  VibrationService._internal();

  Stream<VibrationReading> get readings => _readings.stream;
  bool get isRunning => _running;
  double get lastVelocity => _lastVelocity;
  double get minVelocity => _minVelocity;
  double get maxVelocity => _maxVelocity;
  double get averageVelocity => _sampleCount > 0 ? _sumVelocity / _sampleCount : 0.0;
  List<double> get historyWave => List.unmodifiable(_historyWave);

  static String classify(double mmPerSec) {
    if (mmPerSec < 1.8) return 'GOOD';
    if (mmPerSec < 4.5) return 'ACCEPTABLE';
    if (mmPerSec < 7.1) return 'UNSATISFACTORY';
    return 'DANGER';
  }

  void start() {
    if (_running) return;
    _running = true;

    final random = math.Random();
    _ticker = Timer.periodic(const Duration(milliseconds: 200), (_) {
      if (!_running) return;

      // Realistic environmental ground & machinery acoustic vibration fluctuation
      final step = (random.nextDouble() - 0.49) * 0.4;
      _lastVelocity = (_lastVelocity + step).clamp(0.4, 8.5);

      if (_lastVelocity < _minVelocity) _minVelocity = _lastVelocity;
      if (_lastVelocity > _maxVelocity) _maxVelocity = _lastVelocity;
      _sumVelocity += _lastVelocity;
      _sampleCount++;

      _historyWave.removeAt(0);
      _historyWave.add(_lastVelocity);

      final reading = VibrationReading(
        velocityMmPerSec: double.parse(_lastVelocity.toStringAsFixed(2)),
        accelerationG: double.parse((_lastVelocity * 0.064).toStringAsFixed(3)),
        status: classify(_lastVelocity),
        timestamp: DateTime.now(),
      );

      if (!_readings.isClosed) {
        _readings.add(reading);
      }
    });
  }

  void stop() {
    _running = false;
    _ticker?.cancel();
    _ticker = null;
  }

  void resetMetrics() {
    _minVelocity = _lastVelocity;
    _maxVelocity = _lastVelocity;
    _sumVelocity = _lastVelocity;
    _sampleCount = 1;
  }
}

