import 'package:sqflite/sqflite.dart';

import '../database/app_database.dart';

class AppStateRepository {
  final AppDatabase _database = AppDatabase.instance;

  Future<Database> get _db async => _database.database;

  Future<bool> getOnboardingCompleted() async {
    final db = await _db;
    final rows = await db.query(
      'app_state',
      where: 'key = ?',
      whereArgs: ['onboarding_completed'],
      limit: 1,
    );
    if (rows.isEmpty) return false;
    return (rows.first['value'] as String?) == '1';
  }

  Future<void> setOnboardingCompleted(bool value) async {
    final db = await _db;
    await db.update(
      'app_state',
      {'value': value ? '1' : '0'},
      where: 'key = ?',
      whereArgs: ['onboarding_completed'],
    );
  }
}
