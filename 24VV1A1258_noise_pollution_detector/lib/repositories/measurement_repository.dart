import 'dart:async';

import '../database/database_helper.dart';
import '../models/noise_measurement.dart';
import '../services/api_service.dart';

class SyncResult {
  final int pushed;
  final int pulled;
  final int failed;
  final String? error;

  const SyncResult({
    this.pushed = 0,
    this.pulled = 0,
    this.failed = 0,
    this.error,
  });

  bool get success => error == null && failed == 0;
  bool get hasChanges => pushed > 0 || pulled > 0;

  String get summary {
    if (error != null) return error!;
    if (!hasChanges) return 'Everything is up to date.';
    return 'Synced $pushed upload(s) and $pulled server update(s).';
  }
}

class MeasurementRepository {
  static final MeasurementRepository instance =
      MeasurementRepository._internal();

  final DatabaseHelper _db = DatabaseHelper.instance;
  bool _syncing = false;

  MeasurementRepository._internal();

  Future<List<NoiseMeasurement>> loadMeasurements({bool refresh = true}) async {
    if (refresh) {
      await sync();
    }
    return _db.getMeasurements();
  }

  Future<List<NoiseMeasurement>> getLocalMeasurements() =>
      _db.getMeasurements();

  Future<int> getUnsyncedCount() => _db.getUnsyncedCount();

  Future<NoiseMeasurement> addMeasurement(NoiseMeasurement measurement) async {
    final saved = await _db.insertMeasurement(measurement);
    unawaited(sync());
    return saved;
  }

  Future<void> updateMeasurement(NoiseMeasurement measurement) async {
    await _db.updateLocal(measurement);
    unawaited(sync());
  }

  Future<void> deleteMeasurement(NoiseMeasurement measurement) async {
    final remoteId = measurement.remoteId;
    final localId = measurement.id;
    if (localId != null) {
      await _db.deleteMeasurement(localId);
    }
    if (remoteId != null) {
      try {
        await ApiService.deleteMeasurement(remoteId);
      } catch (_) {
        // Local deletion stays authoritative when offline.
      }
    }
  }

  Future<void> clearLocalData() => _db.deleteAllMeasurements();

  Future<SyncResult> sync() async {
    if (_syncing) {
      return const SyncResult(error: 'Sync already in progress.');
    }

    _syncing = true;
    var pushed = 0;
    var pulled = 0;
    var failed = 0;

    try {
      final pending = await _db.getMeasurements(unsyncedOnly: true);

      for (final measurement in pending) {
        try {
          if (measurement.remoteId != null) {
            await ApiService.updateMeasurement(measurement);
            await _db.markSynced(measurement.clientId, measurement.remoteId!);
          } else {
            final remoteId = await ApiService.createMeasurement(measurement);
            await _db.markSynced(measurement.clientId, remoteId);
          }
          pushed++;
        } catch (_) {
          failed++;
        }
      }

      try {
        final remote = await ApiService.getMeasurements(limit: 2000);
        for (final measurement in remote) {
          await _db.upsertFromServer(measurement);
          pulled++;
        }
      } on ApiException catch (error) {
        return SyncResult(
          pushed: pushed,
          pulled: pulled,
          failed: failed,
          error: error.message,
        );
      }

      return SyncResult(pushed: pushed, pulled: pulled, failed: failed);
    } catch (error) {
      return SyncResult(
        pushed: pushed,
        pulled: pulled,
        failed: failed,
        error: error.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      _syncing = false;
    }
  }

  Future<bool> isServerReachable() => ApiService.checkHealth();
}
