import 'package:flutter_test/flutter_test.dart';
import 'package:noise_pollution_detector/models/noise_measurement.dart';

void main() {
  group('NoiseMeasurement', () {
    test('parses a server row and keeps local wall-clock time', () {
      final measurement = NoiseMeasurement.fromApiMap({
        'id': 42,
        'client_id': 'client-1',
        'decibel': '72.50',
        'noise_level': 'High',
        'timestamp': '2026-11-02 14:35:10',
        'duration': 5,
        'latitude': '17.3850440',
        'longitude': '78.4866710',
        'location_name': 'Test location',
      });

      expect(measurement.remoteId, 42);
      expect(measurement.clientId, 'client-1');
      expect(measurement.decibel, 72.5);
      expect(measurement.dateTime.hour, 14);
      expect(measurement.dateTime.minute, 35);
      expect(measurement.latitude, closeTo(17.385044, 0.0000001));
      expect(measurement.locationName, 'Test location');
      expect(measurement.synced, isTrue);
    });

    test('builds an API payload with SQL-friendly timestamp', () {
      final measurement = NoiseMeasurement(
        clientId: 'abc',
        decibel: 61.234,
        noiseLevel: 'Moderate',
        timestamp: '2026-11-02T09:04:05.000',
        duration: 5,
        synced: false,
      );

      final payload = measurement.toApiMap();
      expect(payload['client_id'], 'abc');
      expect(payload['decibel'], 61.23);
      expect(payload['timestamp'], '2026-11-02 09:04:05');
      expect(payload['noise_level'], 'Moderate');
    });

    test('copyWith marks an edited row as unsynced', () {
      final original = NoiseMeasurement.fromLocalMap({
        'id': 1,
        'remote_id': 10,
        'client_id': 'client-10',
        'decibel': 50,
        'noise_level': 'Moderate',
        'timestamp': '2026-11-02T10:00:00.000',
        'synced': 1,
      });

      final edited = original.copyWith(
        decibel: 75,
        noiseLevel: 'High',
        synced: false,
      );
      expect(edited.id, 1);
      expect(edited.remoteId, 10);
      expect(edited.decibel, 75);
      expect(edited.noiseLevel, 'High');
      expect(edited.synced, isFalse);
    });
  });
}
