import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../models/medication.dart';

/// Schedules (and cancels) daily, meaning-based  medicine reminders as local
/// notifications on the senior's own device — one repeating alarm per med
/// time. Safe no-ops on unsupported platforms.
class MedReminderScheduler {
  MedReminderScheduler(this._plugin);

  final FlutterLocalNotificationsPlugin _plugin;
  bool _tzReady = false;

  static const _channelId = 'snrassist_meds';
  static const _channelName = 'Medicine reminders';
  static const _channelDescription = 'Daily reminders to take your medicines';

  /// Ensures the local timezone database is loaded before scheduling.
  Future<void> _ensureTimezones() async {
    if (_tzReady) return;
    tzdata.initializeTimeZones();
    _tzReady = true;
  }

  /// Replace every scheduled reminder for [meds] with fresh daily alarms for
  /// each active med's schedule times. Called whenever the med plan changes.
  Future<void> scheduleFor({
    required String seniorUid,
    required List<Medication> meds,
  }) async {
    await _ensureTimezones();
    await _cancelAll();

    final active = meds.where((m) => m.isActive).toList();
    var slotIndex = 0;
    for (final med in active) {
      for (final time in med.scheduleTimes) {
        final parsed = _parseTime(time);
        if (parsed == null) continue;
        await _scheduleOne(
          id: _idFor(med, slotIndex),
          hour: parsed.$1,
          minute: parsed.$2,
          title: 'Time to take your medicine',
          body: '${med.name} (${med.dosage.isEmpty ? 'as prescribed' : med.dosage})',
        );
        slotIndex++;
      }
    }
  }

  Future<void> _scheduleOne({
    required int id,
    required int hour,
    required int minute,
    required String title,
    required String body,
  }) async {
    final now = tz.TZDateTime.now(tz.local);
    var trigger = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (trigger.isBefore(now)) {
      trigger = trigger.add(const Duration(days: 1));
    }

    const details = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDescription,
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/launcher_icon',
      color: Color(0xFFF28C38),
      enableVibration: true,
      playSound: true,
    );
    const platform = NotificationDetails(
      android: details,
      iOS: DarwinNotificationDetails(),
    );

    await _plugin.zonedSchedule(
      id,
      title,
      body,
      trigger,
      platform,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      payload: 'med_reminder',
    );
  }

  Future<void> _cancelAll() => _plugin.cancelAll();

  /// Deterministic notification id so edits keep independent alarms.
  int _idFor(Medication med, int slot) =>
      (med.id.hashCode & 0x7fffffff) + slot;

  /// Parses "09:05" -> (9, 5). Returns null for malformed strings.
  (int, int)? _parseTime(String raw) {
    final parts = raw.split(':');
    if (parts.length != 2) return null;
    final h = int.tryParse(parts[0].trim());
    final m = int.tryParse(parts[1].trim());
    if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) {
      return null;
    }
    return (h, m);
  }
}