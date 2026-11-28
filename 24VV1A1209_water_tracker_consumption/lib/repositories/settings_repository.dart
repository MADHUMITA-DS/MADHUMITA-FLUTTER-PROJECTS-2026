import 'package:sqflite/sqflite.dart';

import '../database/app_database.dart';
import '../models/user_settings.dart';

class SettingsRepository {
  final AppDatabase _database = AppDatabase.instance;

  Future<Database> get _db async => _database.database;

  Future<UserSettings?> getSettingsForUser(int userId) async {
    final db = await _db;
    final rows = await db.query(
      'user_settings',
      where: 'user_id = ?',
      whereArgs: [userId],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return UserSettings.fromMap(rows.first);
  }

  Future<int> saveSettings(UserSettings settings) async {
    final db = await _db;
    final existing = await getSettingsForUser(settings.userId);
    if (existing != null) {
      return db.update(
        'user_settings',
        {
          'daily_goal_ml': settings.dailyGoalMl,
          'reminder_enabled': settings.reminderEnabled ? 1 : 0,
          'reminder_start_time': settings.reminderStartTime,
          'reminder_end_time': settings.reminderEndTime,
          'reminder_interval_minutes': settings.reminderIntervalMinutes,
          'theme_mode': settings.themeMode,
          'measurement_unit': settings.measurementUnit,
          'sound_enabled': settings.soundEnabled ? 1 : 0,
          'vibration_enabled': settings.vibrationEnabled ? 1 : 0,
          'updated_at': DateTime.now().toIso8601String(),
        },
        where: 'user_id = ?',
        whereArgs: [settings.userId],
      );
    }
    return db.insert('user_settings', settings.toMap());
  }

  Future<void> ensureSettingsForUser(int userId) async {
    final db = await _db;
    final existing = await getSettingsForUser(userId);
    if (existing != null) return;
    final now = DateTime.now();
    await db.insert('user_settings', {
      'user_id': userId,
      'daily_goal_ml': 2500,
      'reminder_enabled': 0,
      'reminder_start_time': '09:00',
      'reminder_end_time': '20:00',
      'reminder_interval_minutes': 120,
      'theme_mode': 'system',
      'measurement_unit': 'ml',
      'sound_enabled': 1,
      'vibration_enabled': 1,
      'created_at': now.toIso8601String(),
      'updated_at': now.toIso8601String(),
    });
  }

  Future<void> updateDailyGoal(int userId, int goal) async {
    final db = await _db;
    await db.update(
      'user_settings',
      {'daily_goal_ml': goal, 'updated_at': DateTime.now().toIso8601String()},
      where: 'user_id = ?',
      whereArgs: [userId],
    );
  }
}
