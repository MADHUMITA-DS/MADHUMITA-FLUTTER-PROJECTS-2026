import 'package:sqflite/sqflite.dart';

import '../database/app_database.dart';
import '../models/water_intake.dart';

class WaterRepository {
  final AppDatabase _database = AppDatabase.instance;

  Future<Database> get _db async => _database.database;

  Future<int> addWaterIntake({
    required int userId,
    required int amountMl,
    DateTime? consumedAt,
    String? note,
  }) async {
    final db = await _db;
    final intake = WaterIntake(
      userId: userId,
      amountMl: amountMl,
      consumedAt: consumedAt ?? DateTime.now(),
      createdAt: DateTime.now(),
      note: note,
    );
    return db.insert('water_intake', intake.toMap());
  }

  Future<List<WaterIntake>> getAllForUser(int userId) async {
    final db = await _db;
    final rows = await db.query(
      'water_intake',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'consumed_at DESC',
    );
    return rows.map(WaterIntake.fromMap).toList();
  }

  Future<List<WaterIntake>> getForDate(int userId, DateTime date) async {
    final start = DateTime(date.year, date.month, date.day);
    final end = start.add(const Duration(days: 1));
    final db = await _db;
    final rows = await db.query(
      'water_intake',
      where: 'user_id = ? AND consumed_at >= ? AND consumed_at < ?',
      whereArgs: [userId, start.toIso8601String(), end.toIso8601String()],
      orderBy: 'consumed_at ASC',
    );
    return rows.map(WaterIntake.fromMap).toList();
  }

  Future<int> getTotalForDate(int userId, DateTime date) async {
    final items = await getForDate(userId, date);
    return items.fold<int>(0, (sum, item) => sum + item.amountMl);
  }

  Future<void> deleteIntake(int intakeId) async {
    final db = await _db;
    await db.delete('water_intake', where: 'id = ?', whereArgs: [intakeId]);
  }

  Future<int> getTotalThisWeek(int userId) async {
    final now = DateTime.now();
    final start = now.subtract(Duration(days: now.weekday - 1));
    final weekStart = DateTime(start.year, start.month, start.day);
    final db = await _db;
    final rows = await db.rawQuery(
      '''
        SELECT COALESCE(SUM(amount_ml), 0) as total
        FROM water_intake
        WHERE user_id = ? AND consumed_at >= ? AND consumed_at <= ?
      ''',
      [userId, weekStart.toIso8601String(), now.toIso8601String()],
    );
    return (rows.first['total'] as num?)?.toInt() ?? 0;
  }

  Future<int> getTotalThisMonth(int userId) async {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, 1);
    final db = await _db;
    final rows = await db.rawQuery(
      '''
        SELECT COALESCE(SUM(amount_ml), 0) as total
        FROM water_intake
        WHERE user_id = ? AND consumed_at >= ? AND consumed_at <= ?
      ''',
      [userId, start.toIso8601String(), now.toIso8601String()],
    );
    return (rows.first['total'] as num?)?.toInt() ?? 0;
  }

  Future<int> getTotalAllTime(int userId) async {
    final db = await _db;
    final rows = await db.rawQuery(
      'SELECT COALESCE(SUM(amount_ml), 0) as total FROM water_intake WHERE user_id = ?',
      [userId],
    );
    return (rows.first['total'] as num?)?.toInt() ?? 0;
  }

  Future<List<Map<String, dynamic>>> getDailyTotalsForLastDays(
    int userId,
    int days,
  ) async {
    final db = await _db;
    final rows = await db.rawQuery(
      '''
        SELECT date(consumed_at) AS day, SUM(amount_ml) AS total
        FROM water_intake
        WHERE user_id = ? AND consumed_at >= datetime('now', '-$days days')
        GROUP BY date(consumed_at)
        ORDER BY day ASC
      ''',
      [userId],
    );
    return rows;
  }

  Future<int> getGoalMetDays(int userId, int dailyGoalMl) async {
    final db = await _db;
    final rows = await db.rawQuery(
      '''
        SELECT date(consumed_at) AS day, SUM(amount_ml) AS total
        FROM water_intake
        WHERE user_id = ?
        GROUP BY date(consumed_at)
      ''',
      [userId],
    );
    int count = 0;
    for (final row in rows) {
      final total = (row['total'] as num?)?.toInt() ?? 0;
      if (total >= dailyGoalMl) {
        count++;
      }
    }
    return count;
  }
}
