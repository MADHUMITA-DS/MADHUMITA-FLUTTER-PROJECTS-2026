import 'package:sqflite/sqflite.dart';
import '../database/database_constants.dart';
import '../database/database_helper.dart';
import '../models/models.dart';
import 'user_repository.dart';

/// Repository managing gamified achievements and unlock evaluations in SQLite.
class AchievementRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  final UserRepository _userRepo = UserRepository();

  /// Retrieve all achievements merged with user's unlocked status from SQLite
  Future<List<Achievement>> getAchievementsForUser(String userId) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      DatabaseConstants.tableUserAchievements,
      where: 'user_id = ? AND unlocked = 1',
      whereArgs: [userId],
    );

    final Map<String, DateTime> unlockedMap = {};
    for (final row in rows) {
      final id = row['achievement_id'] as String;
      final date = DateTime.tryParse((row['unlocked_date'] as String?) ?? '');
      unlockedMap[id] = date ?? DateTime.now();
    }

    return AchievementDefinitions.all.map((def) {
      final isUnlocked = unlockedMap.containsKey(def.id);
      return def.copyWith(
        unlocked: isUnlocked,
        unlockedDate: isUnlocked ? unlockedMap[def.id] : null,
      );
    }).toList();
  }

  /// Calculates actual progress for an achievement based on real habit data
  int getProgressForAchievement(Achievement ach, List<Habit> habits) {
    switch (ach.id) {
      case 'first_step':
        final total = habits.fold<int>(0, (sum, h) => sum + h.completionCount);
        return total.clamp(0, ach.requiredProgress);

      case '7_day_streak':
      case '30_day_streak':
        final maxStreak = habits.fold<int>(0, (max, h) => h.longestStreak > max ? h.longestStreak : max);
        return maxStreak.clamp(0, ach.requiredProgress);

      case 'green_champion':
      case 'eco_warrior':
        final total = habits.fold<int>(0, (sum, h) => sum + h.completionCount);
        return total.clamp(0, ach.requiredProgress);

      case 'water_saver':
        final waterHabits = habits.where((h) => h.category == 'water').toList();
        final waterCount = waterHabits.fold<int>(0, (sum, h) => sum + h.completionCount);
        return waterCount.clamp(0, ach.requiredProgress);

      case 'recycling_hero':
        final recHabits = habits.where((h) => h.category == 'recycling').toList();
        final recCount = recHabits.fold<int>(0, (sum, h) => sum + h.completionCount);
        return recCount.clamp(0, ach.requiredProgress);

      case 'clean_commuter':
        final transHabits = habits.where((h) => h.category == 'transport').toList();
        final transCount = transHabits.fold<int>(0, (sum, h) => sum + h.completionCount);
        return transCount.clamp(0, ach.requiredProgress);

      case 'energy_master':
        final energyHabits = habits.where((h) => h.category == 'energy').toList();
        final energyCount = energyHabits.fold<int>(0, (sum, h) => sum + h.completionCount);
        return energyCount.clamp(0, ach.requiredProgress);

      case 'earth_guardian':
        final totalCO2 = habits.fold<double>(0, (sum, h) => sum + h.totalCO2Saved);
        return totalCO2.floor().clamp(0, ach.requiredProgress);

      default:
        return 0;
    }
  }

  /// Evaluates all achievements and unlocks any that meet requirements.
  /// Returns list of newly unlocked achievements for celebration popups.
  Future<List<Achievement>> checkAndUnlockAchievements({
    required String userId,
    required List<Habit> habits,
  }) async {
    final currentAchievements = await getAchievementsForUser(userId);
    final List<Achievement> newlyUnlocked = [];
    final db = await _dbHelper.database;

    for (final ach in currentAchievements) {
      if (!ach.unlocked) {
        final progress = getProgressForAchievement(ach, habits);
        if (progress >= ach.requiredProgress) {
          final now = DateTime.now();
          await db.insert(
            DatabaseConstants.tableUserAchievements,
            {
              'user_id': userId,
              'achievement_id': ach.id,
              'unlocked': 1,
              'unlocked_date': now.toIso8601String(),
            },
            conflictAlgorithm: ConflictAlgorithm.replace,
          );

          // Award XP
          await _userRepo.addXP(ach.xpReward);
          newlyUnlocked.add(ach.copyWith(unlocked: true, unlockedDate: now));
        }
      }
    }

    return newlyUnlocked;
  }
}
