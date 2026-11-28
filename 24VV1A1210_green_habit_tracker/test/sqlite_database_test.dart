import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:green_habit_tracker/database/database_constants.dart';
import 'package:green_habit_tracker/database/database_helper.dart';
import 'package:green_habit_tracker/models/models.dart';
import 'package:green_habit_tracker/repositories/achievement_repository.dart';
import 'package:green_habit_tracker/repositories/habit_repository.dart';
import 'package:green_habit_tracker/repositories/settings_repository.dart';
import 'package:green_habit_tracker/repositories/stats_repository.dart';
import 'package:green_habit_tracker/repositories/user_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    // Initialize FFI for tests
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    // Clean database before each test
    await DatabaseHelper.instance.clearAllData();
  });

  tearDownAll(() async {
    await DatabaseHelper.instance.close();
  });

  group('SQLite Database & Schema Tests', () {
    test('All required SQLite tables exist', () async {
      final db = await DatabaseHelper.instance.database;

      final tables = [
        DatabaseConstants.tableUsers,
        DatabaseConstants.tableUserSettings,
        DatabaseConstants.tableHabits,
        DatabaseConstants.tableHabitCompletions,
        DatabaseConstants.tableUserAchievements,
        DatabaseConstants.tableEcoSessions,
        DatabaseConstants.tableDailyRecords,
        DatabaseConstants.tableDailyQuests,
        DatabaseConstants.tableAppSession,
      ];

      for (final table in tables) {
        final res = await db.rawQuery(
          "SELECT name FROM sqlite_master WHERE type='table' AND name=?",
          [table],
        );
        expect(res.isNotEmpty, isTrue, reason: 'Table $table should exist in SQLite');
      }
    });

    test('Foreign key constraints are enabled', () async {
      final db = await DatabaseHelper.instance.database;
      final res = await db.rawQuery('PRAGMA foreign_keys;');
      expect(res.first['foreign_keys'], 1);
    });
  });

  group('User Authentication & Session Tests', () {
    final userRepo = UserRepository();

    test('User registration hashes password and creates settings', () async {
      final res = await userRepo.register(
        name: 'Alice Green',
        email: 'alice@example.com',
        password: 'securePassword123',
        avatarEmoji: '🌿',
      );

      expect(res['success'], isTrue);
      final user = res['user'] as UserAccount;
      expect(user.name, 'Alice Green');
      expect(user.email, 'alice@example.com');
      expect(user.passwordHash, isNot('securePassword123')); // Must be hashed

      // Check settings created
      final settings = await SettingsRepository().getSettings(user.id);
      expect(settings.userId, user.id);
      expect(settings.dailyGoal, 5);
    });

    test('Duplicate email registration is rejected', () async {
      await userRepo.register(
        name: 'Bob',
        email: 'bob@example.com',
        password: 'password123',
      );

      final dupRes = await userRepo.register(
        name: 'Bob Duplicate',
        email: 'bob@example.com',
        password: 'password123',
      );

      expect(dupRes['success'], isFalse);
      expect(dupRes['alreadyExists'], isTrue);
    });

    test('User login verifies hashed password correctly', () async {
      await userRepo.register(
        name: 'Charlie',
        email: 'charlie@example.com',
        password: 'mySecretPassword',
      );

      // Wrong password
      final failLogin = await userRepo.login(
        email: 'charlie@example.com',
        password: 'wrongPassword',
      );
      expect(failLogin['success'], isFalse);

      // Correct password
      final successLogin = await userRepo.login(
        email: 'charlie@example.com',
        password: 'mySecretPassword',
      );
      expect(successLogin['success'], isTrue);
      expect(await userRepo.isLoggedIn(), isTrue);
    });

    test('Demo login automatically works out-of-the-box', () async {
      final res = await userRepo.demoLogin();
      expect(res['success'], isTrue);
      expect(await userRepo.isLoggedIn(), isTrue);

      final profile = await userRepo.getActiveUserProfile();
      expect(profile, isNotNull);
      expect(profile!.email, 'demo@greenhabit.app');
    });
  });

  group('Habit CRUD & Real SQLite Streaks Tests', () {
    final userRepo = UserRepository();
    final habitRepo = HabitRepository();
    late String testUserId;

    setUp(() async {
      final reg = await userRepo.register(
        name: 'Tester',
        email: 'tester@example.com',
        password: 'password123',
      );
      testUserId = (reg['user'] as UserAccount).id;
    });

    test('Default habits are seeded on registration', () async {
      final habits = await habitRepo.getHabitsForUser(testUserId);
      expect(habits.length, greaterThanOrEqualTo(4));
    });

    test('Create custom habit and retrieve it from SQLite', () async {
      final custom = Habit(
        id: 'custom-h-1',
        userId: testUserId,
        name: 'Plant 1 Tree',
        description: 'Plant a local sapling',
        category: 'nature',
        createdDate: DateTime.now(),
        environmentalImpactValue: 21.8,
      );

      await habitRepo.createHabit(custom);
      final retrieved = await habitRepo.getHabitById('custom-h-1');

      expect(retrieved, isNotNull);
      expect(retrieved!.name, 'Plant 1 Tree');
      expect(retrieved.environmentalImpactValue, 21.8);
      expect(retrieved.completionCount, 0);
    });

    test('Toggle completion inserts and recalculates streaks', () async {
      final habits = await habitRepo.getHabitsForUser(testUserId);
      final habit = habits.first;

      final now = DateTime.now();

      // 1. Toggle ON
      final updated = await habitRepo.toggleCompletion(
        habitId: habit.id,
        userId: testUserId,
        date: now,
      );

      expect(updated.isCompletedToday(), isTrue);
      expect(updated.completionCount, 1);
      expect(updated.currentStreak, 1);

      // 2. Toggle OFF (undo)
      final undone = await habitRepo.toggleCompletion(
        habitId: habit.id,
        userId: testUserId,
        date: now,
      );

      expect(undone.isCompletedToday(), isFalse);
      expect(undone.completionCount, 0);
      expect(undone.currentStreak, 0);
    });

    test('Multi-day consecutive streak calculation in SQLite', () async {
      final habits = await habitRepo.getHabitsForUser(testUserId);
      final habit = habits.first;

      final now = DateTime.now();
      // Complete for 3 consecutive days: today, yesterday, 2 days ago
      for (int i = 2; i >= 0; i--) {
        final d = now.subtract(Duration(days: i));
        await habitRepo.toggleCompletion(
          habitId: habit.id,
          userId: testUserId,
          date: d,
        );
      }

      final refreshed = await habitRepo.getHabitById(habit.id);
      expect(refreshed!.completionCount, 3);
      expect(refreshed.currentStreak, 3);
      expect(refreshed.longestStreak, 3);
    });
  });

  group('Data Persistence Across SQLite Restart Test', () {
    test('Data survives database close and reopen', () async {
      final userRepo = UserRepository();
      final habitRepo = HabitRepository();

      // Register and create habit
      final reg = await userRepo.register(
        name: 'Persistent User',
        email: 'persist@example.com',
        password: 'password123',
      );
      final userId = (reg['user'] as UserAccount).id;

      final habit = Habit(
        id: 'persistent-habit-42',
        userId: userId,
        name: 'Cold Water Laundry',
        category: 'energy',
        createdDate: DateTime.now(),
        environmentalImpactValue: 1.5,
      );
      await habitRepo.createHabit(habit);
      await habitRepo.toggleCompletion(
        habitId: 'persistent-habit-42',
        userId: userId,
        date: DateTime.now(),
      );

      // SIMULATE APP CLOSE & RESTART:
      await DatabaseHelper.instance.close();

      // RE-OPEN DATABASE & QUERY:
      final restartedHabit = await habitRepo.getHabitById('persistent-habit-42');
      expect(restartedHabit, isNotNull);
      expect(restartedHabit!.name, 'Cold Water Laundry');
      expect(restartedHabit.isCompletedToday(), isTrue);
      expect(restartedHabit.currentStreak, 1);

      final restartedUser = await userRepo.getActiveUserProfile();
      expect(restartedUser, isNotNull);
      expect(restartedUser!.email, 'persist@example.com');
    });
  });

  group('Stats & Achievements SQLite Tests', () {
    test('Weekly completion query aggregates real counts', () async {
      final userRepo = UserRepository();
      final habitRepo = HabitRepository();
      final statsRepo = StatsRepository();

      final reg = await userRepo.register(
        name: 'Stats User',
        email: 'stats@example.com',
        password: 'password123',
      );
      final userId = (reg['user'] as UserAccount).id;

      final habits = await habitRepo.getHabitsForUser(userId);
      final habit = habits.first;

      await habitRepo.toggleCompletion(
        habitId: habit.id,
        userId: userId,
        date: DateTime.now(),
      );

      final weekly = await statsRepo.getWeeklyCompletionData(userId);
      expect(weekly.length, 7);

      final todayEntry = weekly.firstWhere((w) => w['isToday'] == true);
      expect(todayEntry['count'], 1);
    });

    test('Achievement unlocks automatically when completion threshold met', () async {
      final userRepo = UserRepository();
      final habitRepo = HabitRepository();
      final achRepo = AchievementRepository();

      final reg = await userRepo.register(
        name: 'Achiever',
        email: 'achiever@example.com',
        password: 'password123',
      );
      final userId = (reg['user'] as UserAccount).id;

      final habits = await habitRepo.getHabitsForUser(userId);
      // Complete first step habit
      await habitRepo.toggleCompletion(
        habitId: habits.first.id,
        userId: userId,
        date: DateTime.now(),
      );

      final updatedHabits = await habitRepo.getHabitsForUser(userId);
      final newlyUnlocked = await achRepo.checkAndUnlockAchievements(
        userId: userId,
        habits: updatedHabits,
      );

      expect(newlyUnlocked.any((a) => a.id == 'first_step'), isTrue);

      final userProfile = await userRepo.getActiveUserProfile();
      expect(userProfile!.xp, greaterThan(0));
    });
  });
}
