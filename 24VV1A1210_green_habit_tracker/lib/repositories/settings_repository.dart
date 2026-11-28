import 'package:sqflite/sqflite.dart';
import '../database/database_constants.dart';
import '../database/database_helper.dart';
import '../models/models.dart';

/// Repository for managing User Settings in SQLite.
class SettingsRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  /// Retrieve settings for a specific user. If none exist, returns default AppSettings.
  Future<AppSettings> getSettings(String userId) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      DatabaseConstants.tableUserSettings,
      where: 'user_id = ?',
      whereArgs: [userId],
      limit: 1,
    );

    if (rows.isNotEmpty) {
      return AppSettings.fromMap(rows.first);
    }

    // Default settings
    return AppSettings(userId: userId);
  }

  /// Save or update user settings
  Future<void> saveSettings(AppSettings settings) async {
    final db = await _dbHelper.database;
    await db.insert(
      DatabaseConstants.tableUserSettings,
      settings.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Update dark mode specifically
  Future<void> setDarkMode(String userId, bool enabled) async {
    final settings = await getSettings(userId);
    await saveSettings(settings.copyWith(darkModeEnabled: enabled));
  }
}
