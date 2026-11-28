import 'package:flutter/foundation.dart';

import '../../data/repositories/emergency_alert_repository.dart';
import '../../data/repositories/medication_repository.dart';
import '../../models/emergency_alert.dart';
import '../../models/enums.dart';
import 'device_status_service.dart';

/// Watches a senior's real-world signals while the app is running and raises
/// the alerts that only the device itself can detect: a missed medicine dose
/// and a dangerously low battery. Every alert uses a deterministic id so a
/// re-sweep never duplicates it (raiseAlert is idempotent).
class HealthMonitorService {
  HealthMonitorService(
    this._alerts,
    this._meds,
    this._device,
  );

  final EmergencyAlertRepository _alerts;
  final MedicationRepository _meds;
  final DeviceStatusService _device;

  static const int lowBatteryPercent = 15;

  /// A dose is only reported missed once it is this many minutes past its
  /// scheduled time, so last-minute logging still cancels the alert.
  static const int missedGraceMinutes = 30;

  /// Runs one pass of the battery + missed-dose checks. Never throws —
  /// transient Firestore/hardware failures just degrade to no-op.
  Future<void> sweep({
    required String seniorUid,
    required List<String> caregiverIds,
  }) async {
    if (caregiverIds.isEmpty) return;
    await Future.wait([
      _sweepMissed(seniorUid, caregiverIds),
      _sweepBattery(seniorUid, caregiverIds),
    ]);
  }

  Future<void> _sweepMissed(
    String seniorUid,
    List<String> caregiverIds,
  ) async {
    try {
      final now = DateTime.now();
      final startOfDay = DateTime(now.year, now.month, now.day);
      final meds = await _meds.fetchActiveMedsForSenior(seniorUid);
      if (meds.isEmpty) return;

      final logs = await _meds.fetchLogsForSeniorSince(seniorUid, startOfDay);
      final responded = <String>{};
      for (final log in logs) {
        responded.add('${log.medicationId}_${_clockKey(log.scheduledTime)}');
      }

      for (final med in meds) {
        for (final time in med.scheduleTimes) {
          final slot = _slotFor(now, time);
          if (slot == null) continue;
          if (now.difference(slot).inMinutes < missedGraceMinutes) continue;
          if (responded.contains('${med.id}_${_clockKey(slot)}')) continue;

          final alertId = '${med.id}_miss_${_clockKey(slot)}';
          if (await _alerts.alertDocExists(alertId)) continue;

          await _alerts.raiseAlert(EmergencyAlert(
            id: alertId,
            seniorId: seniorUid,
            caregiverIds: caregiverIds,
            type: EmergencyAlertType.medMissed,
            timestamp: now,
          ));
          debugPrint('[HealthMonitor] med_missed: ${med.name} @ $time');
        }
      }
    } catch (e) {
      debugPrint('[HealthMonitor] med sweep skipped: $e');
    }
  }

  Future<void> _sweepBattery(
    String seniorUid,
    List<String> caregiverIds,
  ) async {
    try {
      final level = await _device.batteryLevel();
      if (level <= 0 || level > lowBatteryPercent) return;

      final now = DateTime.now();
      final dayKey =
          '${now.year}_${now.month.toString().padLeft(2, '0')}'
          '${now.day.toString().padLeft(2, '0')}';
      final alertId = '${seniorUid}_lowbat_$dayKey';
      if (await _alerts.alertDocExists(alertId)) return;

      await _alerts.raiseAlert(EmergencyAlert(
        id: alertId,
        seniorId: seniorUid,
        caregiverIds: caregiverIds,
        type: EmergencyAlertType.lowBattery,
        timestamp: now,
      ));
      debugPrint('[HealthMonitor] low_battery: $level%');
    } catch (e) {
      debugPrint('[HealthMonitor] battery sweep skipped: $e');
    }
  }

  /// Parses a "HH:mm" schedule time into today's DateTime for [now].
  DateTime? _slotFor(DateTime now, String clock) {
    final parts = clock.split(':');
    if (parts.length != 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return null;
    return DateTime(now.year, now.month, now.day, hour, minute);
  }

  String _clockKey(DateTime t) {
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$h$m';
  }
}