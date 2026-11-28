import 'package:sqflite/sqflite.dart';
import '../database/database_constants.dart';
import '../database/database_helper.dart';
import '../models/models.dart';
import 'user_repository.dart';

/// Repository responsible for aggregating real statistics, charts data,
/// environmental impact calculations, and eco sessions in SQLite.
class StatsRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  final UserRepository _userRepo = UserRepository();

  /// Weekly completion count for the past 7 days (including today)
  /// Returns a list of maps with day label, date, count, and target.
  Future<List<Map<String, dynamic>>> getWeeklyCompletionData(String userId) async {
    final db = await _dbHelper.database;
    final now = DateTime.now();
    final List<Map<String, dynamic>> weeklyData = [];

    const weekDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    for (int i = 6; i >= 0; i--) {
      final day = now.subtract(Duration(days: i));
      final dateStr = _formatDate(day);

      final count = Sqflite.firstIntValue(await db.rawQuery(
        '''
        SELECT COUNT(*) FROM ${DatabaseConstants.tableHabitCompletions}
        WHERE user_id = ? AND completion_date = ?
        ''',
        [userId, dateStr],
      )) ?? 0;

      final weekdayName = weekDays[day.weekday - 1];

      weeklyData.add({
        'day': weekdayName,
        'date': dateStr,
        'count': count,
        'isToday': i == 0,
      });
    }

    return weeklyData;
  }

  /// Calculates breakdown of completions and habits by category for charts
  Future<Map<String, double>> getCategoryDistribution(String userId) async {
    final db = await _dbHelper.database;

    final rows = await db.rawQuery(
      '''
      SELECT h.category, COUNT(c.id) as completion_count
      FROM ${DatabaseConstants.tableHabits} h
      LEFT JOIN ${DatabaseConstants.tableHabitCompletions} c ON h.id = c.habit_id
      WHERE h.user_id = ?
      GROUP BY h.category
      ''',
      [userId],
    );

    final Map<String, double> distribution = {};
    for (final r in rows) {
      final category = (r['category'] as String?) ?? 'lifestyle';
      final count = (r['completion_count'] as num?)?.toDouble() ?? 0.0;
      distribution[category] = count;
    }

    return distribution;
  }

  /// Calculates total scientific carbon and environmental savings
  Future<Map<String, dynamic>> getEnvironmentalImpact(String userId, List<Habit> habits) async {
    double totalCO2 = 0.0;
    int totalCompletions = 0;

    for (final h in habits) {
      totalCO2 += h.totalCO2Saved;
      totalCompletions += h.completionCount;
    }

    // Add CO2 from eco sessions
    final db = await _dbHelper.database;
    final ecoSessionRows = await db.rawQuery(
      'SELECT SUM(co2_saved) as total_session_co2 FROM ${DatabaseConstants.tableEcoSessions} WHERE user_id = ?',
      [userId],
    );
    final sessionCO2 = (ecoSessionRows.first['total_session_co2'] as num?)?.toDouble() ?? 0.0;
    totalCO2 += sessionCO2;

    // Equivalency formulas:
    // 1 mature tree absorbs ~21.8 kg CO2/year -> tree equivalent = totalCO2 / 21.8
    // Average vehicle emits ~0.404 kg CO2/mile -> miles avoided = totalCO2 / 0.404
    // Water conservation rate
    final treesEquivalent = (totalCO2 / 21.8);
    final carMilesAvoided = (totalCO2 / 0.404);
    final waterSavedLiters = (totalCO2 * 12.5); // estimated water saved through reduced production footprints

    return {
      'totalCO2Kg': totalCO2,
      'totalCompletions': totalCompletions,
      'treesEquivalent': treesEquivalent,
      'carMilesAvoided': carMilesAvoided,
      'waterSavedLiters': waterSavedLiters,
    };
  }

  /// Save live eco session stopwatch log
  Future<void> saveEcoSession(EcoSession session) async {
    final db = await _dbHelper.database;
    await db.insert(DatabaseConstants.tableEcoSessions, session.toMap());

    // Award XP
    await _userRepo.addXP(session.xpEarned);
  }

  /// Retrieve all logged eco stopwatch sessions
  Future<List<EcoSession>> getEcoSessions(String userId) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      DatabaseConstants.tableEcoSessions,
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'created_at DESC',
      limit: 50,
    );

    return rows.map((r) => EcoSession.fromMap(r)).toList();
  }

  /// Check if daily quest is completed today
  Future<bool> isQuestCompletedToday(String userId) async {
    final db = await _dbHelper.database;
    final today = _formatDate(DateTime.now());
    final rows = await db.query(
      DatabaseConstants.tableDailyQuests,
      where: 'user_id = ? AND quest_date = ? AND completed = 1',
      whereArgs: [userId, today],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  /// Mark daily quest completed and award XP
  Future<void> markQuestCompletedToday(String userId) async {
    final db = await _dbHelper.database;
    final today = _formatDate(DateTime.now());
    await db.insert(
      DatabaseConstants.tableDailyQuests,
      {
        'user_id': userId,
        'quest_date': today,
        'completed': 1,
        'created_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    await _userRepo.addXP(30);
  }

  static String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }
}
