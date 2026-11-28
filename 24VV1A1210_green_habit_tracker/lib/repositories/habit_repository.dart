import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';
import '../database/database_constants.dart';
import '../database/database_helper.dart';
import '../models/models.dart';

/// Repository handling all Habit & Completion database operations in SQLite.
class HabitRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  static const _uuid = Uuid();

  /// Retrieve all habits for a specific user, with all historical completion dates joined.
  Future<List<Habit>> getHabitsForUser(String userId) async {
    final db = await _dbHelper.database;

    final habitRows = await db.query(
      DatabaseConstants.tableHabits,
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'created_date DESC',
    );

    if (habitRows.isEmpty) return [];

    final List<Habit> result = [];
    for (final row in habitRows) {
      final habitId = row['id'] as String;
      final completionRows = await db.query(
        DatabaseConstants.tableHabitCompletions,
        columns: ['completion_date'],
        where: 'habit_id = ?',
        whereArgs: [habitId],
        orderBy: 'completion_date ASC',
      );

      final completionDates = completionRows
          .map((r) => r['completion_date'] as String)
          .toList();

      result.add(Habit.fromMap(row, completions: completionDates));
    }

    return result;
  }

  /// Get single habit by ID
  Future<Habit?> getHabitById(String habitId) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      DatabaseConstants.tableHabits,
      where: 'id = ?',
      whereArgs: [habitId],
      limit: 1,
    );

    if (rows.isEmpty) return null;

    final completionRows = await db.query(
      DatabaseConstants.tableHabitCompletions,
      columns: ['completion_date'],
      where: 'habit_id = ?',
      whereArgs: [habitId],
      orderBy: 'completion_date ASC',
    );

    final completionDates = completionRows
        .map((r) => r['completion_date'] as String)
        .toList();

    return Habit.fromMap(rows.first, completions: completionDates);
  }

  /// Create a new habit in SQLite
  Future<void> createHabit(Habit habit) async {
    final db = await _dbHelper.database;
    await db.insert(
      DatabaseConstants.tableHabits,
      habit.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Update an existing habit
  Future<void> updateHabit(Habit habit) async {
    final db = await _dbHelper.database;
    await db.update(
      DatabaseConstants.tableHabits,
      habit.toMap(),
      where: 'id = ?',
      whereArgs: [habit.id],
    );
  }

  /// Delete a habit and all associated completion records (cascaded)
  Future<void> deleteHabit(String habitId) async {
    final db = await _dbHelper.database;
    await db.delete(
      DatabaseConstants.tableHabits,
      where: 'id = ?',
      whereArgs: [habitId],
    );
    await db.delete(
      DatabaseConstants.tableHabitCompletions,
      where: 'habit_id = ?',
      whereArgs: [habitId],
    );
  }

  /// Toggle completion of a habit for a given date ('YYYY-MM-DD').
  /// Returns the updated Habit with freshly recalculated streaks.
  Future<Habit> toggleCompletion({
    required String habitId,
    required String userId,
    required DateTime date,
  }) async {
    final db = await _dbHelper.database;
    final dateStr = _formatDate(date);

    final existing = await db.query(
      DatabaseConstants.tableHabitCompletions,
      where: 'habit_id = ? AND completion_date = ?',
      whereArgs: [habitId, dateStr],
      limit: 1,
    );

    if (existing.isNotEmpty) {
      // Remove completion
      await db.delete(
        DatabaseConstants.tableHabitCompletions,
        where: 'habit_id = ? AND completion_date = ?',
        whereArgs: [habitId, dateStr],
      );
    } else {
      // Add completion
      await db.insert(
        DatabaseConstants.tableHabitCompletions,
        {
          'habit_id': habitId,
          'user_id': userId,
          'completion_date': dateStr,
          'created_at': DateTime.now().toIso8601String(),
        },
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }

    // Recalculate streaks and update habit record
    return await _recalculateAndUpdateHabitStreaks(habitId);
  }

  /// Recalculates current and longest streak from actual SQLite completion dates
  Future<Habit> _recalculateAndUpdateHabitStreaks(String habitId) async {
    final db = await _dbHelper.database;

    final completionRows = await db.query(
      DatabaseConstants.tableHabitCompletions,
      columns: ['completion_date'],
      where: 'habit_id = ?',
      whereArgs: [habitId],
      orderBy: 'completion_date ASC',
    );

    final completionDates = completionRows
        .map((r) => r['completion_date'] as String)
        .toList();

    final currentStreak = calculateCurrentStreak(completionDates);
    final longestStreak = calculateLongestStreak(completionDates);

    await db.update(
      DatabaseConstants.tableHabits,
      {
        'current_streak': currentStreak,
        'longest_streak': longestStreak,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [habitId],
    );

    final habit = await getHabitById(habitId);
    return habit!;
  }

  /// Calculates current consecutive streak up to today (or yesterday)
  static int calculateCurrentStreak(List<String> completionDates) {
    if (completionDates.isEmpty) return 0;

    final dateSet = completionDates.map((d) => DateTime.parse(d)).toSet();
    final now = DateTime.now();
    DateTime checkDate = DateTime(now.year, now.month, now.day);

    // If not completed today, check if streak is alive from yesterday
    if (!dateSet.contains(checkDate)) {
      checkDate = checkDate.subtract(const Duration(days: 1));
      if (!dateSet.contains(checkDate)) {
        return 0;
      }
    }

    int streak = 0;
    while (dateSet.contains(checkDate)) {
      streak++;
      checkDate = checkDate.subtract(const Duration(days: 1));
    }

    return streak;
  }

  /// Calculates all-time longest streak in days
  static int calculateLongestStreak(List<String> completionDates) {
    if (completionDates.isEmpty) return 0;

    final sortedDates = completionDates.map((d) => DateTime.parse(d)).toList()..sort();

    int longest = 1;
    int current = 1;

    for (int i = 1; i < sortedDates.length; i++) {
      final prev = sortedDates[i - 1];
      final curr = sortedDates[i];

      final diffInDays = curr.difference(prev).inDays;
      if (diffInDays == 1) {
        current++;
        if (current > longest) longest = current;
      } else if (diffInDays > 1) {
        current = 1;
      }
    }

    return longest;
  }

  /// Seeds default curated eco habits for a newly created user account
  Future<void> seedDefaultHabits(String userId) async {
    final existing = await getHabitsForUser(userId);
    if (existing.isNotEmpty) return;

    final now = DateTime.now();
    final defaultHabits = [
      Habit(
        id: _uuid.v4(),
        userId: userId,
        name: 'Reusable Water Bottle',
        description: 'Drink from a reusable bottle and eliminate single-use plastics',
        category: 'water',
        icon: 'water_drop_outlined',
        frequency: 'Daily',
        createdDate: now,
        environmentalImpactValue: 0.8,
      ),
      Habit(
        id: _uuid.v4(),
        userId: userId,
        name: 'Eco-Friendly Commute',
        description: 'Walk, cycle, or take public transit for local travel',
        category: 'transport',
        icon: 'directions_bike_outlined',
        frequency: 'Daily',
        createdDate: now,
        environmentalImpactValue: 2.0,
      ),
      Habit(
        id: _uuid.v4(),
        userId: userId,
        name: 'Proper Waste Sorting',
        description: 'Segregate dry recyclables, compost, and electronic waste',
        category: 'recycling',
        icon: 'recycling_outlined',
        frequency: 'Daily',
        createdDate: now,
        environmentalImpactValue: 0.4,
      ),
      Habit(
        id: _uuid.v4(),
        userId: userId,
        name: 'Power Down Standby Devices',
        description: 'Switch off power strips and idle appliances before bed',
        category: 'energy',
        icon: 'lightbulb_outline',
        frequency: 'Daily',
        createdDate: now,
        environmentalImpactValue: 1.2,
      ),
      Habit(
        id: _uuid.v4(),
        userId: userId,
        name: 'Nourish Houseplants',
        description: 'Tend to green plants and indoor air-purifying foliage',
        category: 'nature',
        icon: 'eco_outlined',
        frequency: 'Daily',
        createdDate: now,
        environmentalImpactValue: 0.5,
      ),
    ];

    final db = await _dbHelper.database;
    final batch = db.batch();
    for (final habit in defaultHabits) {
      batch.insert(
        DatabaseConstants.tableHabits,
        habit.toMap(),
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
    await batch.commit(noResult: true);
  }

  static String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }
}
