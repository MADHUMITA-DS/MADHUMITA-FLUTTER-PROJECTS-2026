import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  static Future<void> init() async {
    if (kIsWeb) return;

    tz.initializeTimeZones();
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings();
    const settings = InitializationSettings(android: android, iOS: ios);
    await _notifications.initialize(settings);
    final androidPlugin = _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await androidPlugin?.requestNotificationsPermission();
  }

  static Future<void> scheduleDailyReminders({
    required bool enabled,
    required String startTime,
    required String endTime,
    required int intervalMinutes,
  }) async {
    if (kIsWeb) return;

    if (!enabled) {
      await _notifications.cancelAll();
      return;
    }

    final start = _parseTime(startTime);
    final end = _parseTime(endTime);
    if (start == null || end == null) return;

    final now = DateTime.now();
    final startDate = DateTime(
      now.year,
      now.month,
      now.day,
      start.hour,
      start.minute,
    );
    final endDate = DateTime(
      now.year,
      now.month,
      now.day,
      end.hour,
      end.minute,
    );

    final scheduledTimes = <DateTime>[];
    var current = startDate;
    while (current.isBefore(endDate) || current.isAtSameMomentAs(endDate)) {
      scheduledTimes.add(current);
      current = current.add(Duration(minutes: intervalMinutes));
    }

    await _notifications.cancelAll();
    for (var i = 0; i < scheduledTimes.length; i++) {
      final scheduled = scheduledTimes[i];
      final timezoneTime = tz.TZDateTime.from(scheduled, tz.local);
      await _notifications.zonedSchedule(
        100 + i,
        'Hydration reminder',
        'A quick sip can keep your day on track.',
        timezoneTime,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'water_reminders',
            'Water Reminders',
            channelDescription: 'Reminders to drink water regularly',
            importance: Importance.max,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    }
  }

  static DateTime? _parseTime(String value) {
    try {
      final parts = value.split(':');
      if (parts.length != 2) return null;
      final hour = int.parse(parts[0]);
      final minute = int.parse(parts[1]);
      return DateTime(2024, 1, 1, hour, minute);
    } catch (_) {
      return null;
    }
  }
}
