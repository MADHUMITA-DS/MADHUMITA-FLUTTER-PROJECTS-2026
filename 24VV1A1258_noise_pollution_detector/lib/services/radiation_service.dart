import 'dart:async';
import 'dart:math' as math;

class RadiationReading {
  final double uSvPerHour; // µSv/h
  final int countsPerMin; // CPM
  final double cumulativeDoseMsv; // mSv
  final String status;
  final DateTime timestamp;

  const RadiationReading({
    required this.uSvPerHour,
    required this.countsPerMin,
    required this.cumulativeDoseMsv,
    required this.status,
    required this.timestamp,
  });
}

class RadiationService {
  static final RadiationService instance = RadiationService._internal();

  final StreamController<RadiationReading> _readings =
      StreamController<RadiationReading>.broadcast();
  Timer? _ticker;
  bool _running = false;

  double _lastUsv = 0.14; // Typical normal background ~0.10 - 0.18 µSv/h
  double _minUsv = 0.14;
  double _maxUsv = 0.14;
  double _sumUsv = 0.14;
  int _sampleCount = 1;
  double _cumulativeDoseMsv = 0.0034; // mSv

  final List<double> _historyWave = List.filled(30, 0.14, growable: true);

  RadiationService._internal();

  Stream<RadiationReading> get readings => _readings.stream;
  bool get isRunning => _running;
  double get lastUsv => _lastUsv;
  double get minUsv => _minUsv;
  double get maxUsv => _maxUsv;
  double get averageUsv => _sampleCount > 0 ? _sumUsv / _sampleCount : 0.0;
  double get cumulativeDoseMsv => _cumulativeDoseMsv;
  List<double> get historyWave => List.unmodifiable(_historyWave);

  static String classify(double uSv) {
    if (uSv < 0.30) return 'SAFE';
    if (uSv < 1.00) return 'PERMISSIBLE';
    if (uSv < 2.50) return 'HIGH ALERT';
    return 'DANGER';
  }

  void start() {
    if (_running) return;
    _running = true;

    final random = math.Random();
    _ticker = Timer.periodic(const Duration(milliseconds: 300), (_) {
      if (!_running) return;

      // Realistic environmental gamma background scintillation fluctuation
      final drift = (random.nextDouble() - 0.49) * 0.03;
      _lastUsv = (_lastUsv + drift).clamp(0.08, 3.2);

      if (_lastUsv < _minUsv) _minUsv = _lastUsv;
      if (_lastUsv > _maxUsv) _maxUsv = _lastUsv;
      _sumUsv += _lastUsv;
      _sampleCount++;

      // Cumulative dose integration (0.3s interval)
      _cumulativeDoseMsv += (_lastUsv * 0.001) * (0.3 / 3600.0);

      _historyWave.removeAt(0);
      _historyWave.add(_lastUsv);

      final cpm = (_lastUsv * 120.0).round();

      final reading = RadiationReading(
        uSvPerHour: double.parse(_lastUsv.toStringAsFixed(3)),
        countsPerMin: cpm,
        cumulativeDoseMsv: double.parse(_cumulativeDoseMsv.toStringAsFixed(5)),
        status: classify(_lastUsv),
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
    _minUsv = _lastUsv;
    _maxUsv = _lastUsv;
    _sumUsv = _lastUsv;
    _sampleCount = 1;
  }
}

