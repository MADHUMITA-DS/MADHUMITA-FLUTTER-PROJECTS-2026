import 'models/models.dart';
import 'repositories/habit_repository.dart';
import 'repositories/user_repository.dart';
import 'repositories/settings_repository.dart';
import 'repositories/achievement_repository.dart';
import 'repositories/stats_repository.dart';
import 'database/database_helper.dart';
import 'database/database_constants.dart';

export 'services/auth_service.dart';
export 'services/habit_service.dart';
export 'repositories/habit_repository.dart';
export 'repositories/user_repository.dart';
export 'repositories/settings_repository.dart';
export 'repositories/achievement_repository.dart';
export 'repositories/stats_repository.dart';
export 'database/database_helper.dart';
export 'database/database_constants.dart';

/// Clean Database Service adapter routing through SQLite repositories
class DatabaseService {
  static final HabitRepository _habitRepo = HabitRepository();
  static final UserRepository _userRepo = UserRepository();
  static final SettingsRepository _settingsRepo = SettingsRepository();
  static final AchievementRepository _achRepo = AchievementRepository();
  static final StatsRepository _statsRepo = StatsRepository();

  static Future<String> _getUserId() async {
    final active = await _userRepo.getActiveUserId();
    return active ?? 'demo-user-id';
  }

  // Habits
  static Future<List<Habit>> getAllHabits() async {
    final userId = await _getUserId();
    return await _habitRepo.getHabitsForUser(userId);
  }

  static Future<void> saveHabits(List<Habit> habits) async {
    for (final h in habits) {
      await _habitRepo.createHabit(h);
    }
  }

  static Future<void> addHabit(Habit habit) async {
    await _habitRepo.createHabit(habit);
  }

  static Future<void> updateHabit(Habit updatedHabit) async {
    await _habitRepo.updateHabit(updatedHabit);
  }

  static Future<void> deleteHabit(String habitId) async {
    await _habitRepo.deleteHabit(habitId);
  }

  static Future<Habit?> getHabitById(String id) async {
    return await _habitRepo.getHabitById(id);
  }

  // User Profile
  static Future<UserProfile> getUserProfile() async {
    final profile = await _userRepo.getActiveUserProfile();
    return profile ?? UserProfile(name: 'Eco Pioneer');
  }

  static Future<void> saveUserProfile(UserProfile profile) async {
    await _userRepo.updateProfile(name: profile.name, avatarEmoji: profile.avatarEmoji);
  }

  static Future<void> updateUserXP(int xpGain) async {
    await _userRepo.addXP(xpGain);
  }

  // Settings
  static Future<AppSettings> getSettings() async {
    final userId = await _getUserId();
    return await _settingsRepo.getSettings(userId);
  }

  static Future<void> saveSettings(AppSettings settings) async {
    await _settingsRepo.saveSettings(settings);
  }

  // Achievements
  static Future<List<Achievement>> getAllAchievements() async {
    final userId = await _getUserId();
    return await _achRepo.getAchievementsForUser(userId);
  }

  // Accounts
  static Future<List<UserAccount>> getAllAccounts() async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(DatabaseConstants.tableUsers);
    return rows.map((r) => UserAccount.fromMap(r)).toList();
  }

  // Eco Sessions & Quests
  static Future<void> saveEcoSession({
    required String activityName,
    required int durationSeconds,
    required double co2Saved,
    required double resourceSaved,
    required String resourceUnit,
    required int xpEarned,
  }) async {
    final userId = await _getUserId();
    await _statsRepo.saveEcoSession(
      EcoSession(
        userId: userId,
        activityName: activityName,
        durationSeconds: durationSeconds,
        co2Saved: co2Saved,
        resourceSaved: resourceSaved,
        resourceUnit: resourceUnit,
        xpEarned: xpEarned,
        createdAt: DateTime.now(),
      ),
    );
  }

  static Future<List<Map<String, dynamic>>> getEcoSessions() async {
    final userId = await _getUserId();
    final sessions = await _statsRepo.getEcoSessions(userId);
    return sessions.map((s) => s.toMap()).toList();
  }

  static Future<bool> isQuestCompletedToday() async {
    final userId = await _getUserId();
    return await _statsRepo.isQuestCompletedToday(userId);
  }

  static Future<void> markQuestCompletedToday() async {
    final userId = await _getUserId();
    await _statsRepo.markQuestCompletedToday(userId);
  }

  static Future<void> addImpactToToday(double additionalCo2) async {
    final userId = await _getUserId();
    final now = DateTime.now();
    final dateStr = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final db = await DatabaseHelper.instance.database;
    await db.rawInsert('''
      INSERT INTO ${DatabaseConstants.tableDailyRecords} (user_id, record_date, score, co2_saved, created_at)
      VALUES (?, ?, 1.0, ?, ?)
      ON CONFLICT(user_id, record_date) DO UPDATE SET co2_saved = co2_saved + ?;
    ''', [userId, dateStr, additionalCo2, now.toIso8601String(), additionalCo2]);
  }

  static Future<List<Map<String, dynamic>>> getDailyRecords() async {
    final userId = await _getUserId();
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      DatabaseConstants.tableDailyRecords,
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'record_date DESC',
    );
    return rows;
  }

  // Clear data
  static Future<void> clearAllData() async {
    await DatabaseHelper.instance.clearAllData();
  }
}

/// Backward compatible HabitService
class HabitService {
  static final HabitRepository _habitRepo = HabitRepository();

  static int calculateCurrentStreak(Habit habit) {
    return HabitRepository.calculateCurrentStreak(habit.completionDates);
  }

  static int calculateLongestStreak(Habit habit) {
    return HabitRepository.calculateLongestStreak(habit.completionDates);
  }

  static Future<Habit> completeHabitToday(Habit habit) async {
    final updated = await _habitRepo.toggleCompletion(
      habitId: habit.id,
      userId: habit.userId,
      date: DateTime.now(),
    );
    return updated;
  }

  static Future<Habit> undoTodayCompletion(Habit habit) async {
    if (habit.isCompletedToday()) {
      return await _habitRepo.toggleCompletion(
        habitId: habit.id,
        userId: habit.userId,
        date: DateTime.now(),
      );
    }
    return habit;
  }
}

/// Backward compatible AchievementService
class AchievementService {
  static final AchievementRepository _achRepo = AchievementRepository();

  static int getProgressForAchievement(Achievement ach, List<Habit> habits) {
    return _achRepo.getProgressForAchievement(ach, habits);
  }

  static Future<void> checkAndUnlockAchievements(List<Habit> habits, UserProfile profile) async {
    await _achRepo.checkAndUnlockAchievements(userId: profile.id, habits: habits);
  }
}
