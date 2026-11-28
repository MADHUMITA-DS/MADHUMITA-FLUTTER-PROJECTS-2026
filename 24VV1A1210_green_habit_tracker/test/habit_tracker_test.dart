import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:green_habit_tracker/models.dart';
import 'package:green_habit_tracker/services.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    DatabaseHelper.ensureFfiInitialized();
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await DatabaseService.clearAllData();
  });

  group('Habit Model Tests', () {
    test('Habit serialization to and from JSON', () {
      final now = DateTime.now();
      final habit = Habit(
        id: 'habit-123',
        name: 'Save Electricity',
        description: 'Turn off unnecessary lights',
        category: 'energy',
        icon: 'lightbulb_outline',
        frequency: 'Daily',
        createdDate: now,
        environmentalImpactValue: 1.2,
      );

      final json = habit.toJson();
      final fromJson = Habit.fromJson(json);

      expect(fromJson.id, habit.id);
      expect(fromJson.name, habit.name);
      expect(fromJson.category, habit.category);
      expect(fromJson.environmentalImpactValue, 1.2);
    });

    test('Habit completion and streak calculations', () {
      final now = DateTime.now();
      final todayStr = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

      final habit = Habit(
        id: 'habit-1',
        name: 'Walk',
        description: 'Walk outside',
        category: 'transport',
        icon: 'directions_bike_outlined',
        frequency: 'Daily',
        createdDate: now,
        completionDates: [todayStr],
      );

      expect(habit.isCompletedOn(now), isTrue);
      expect(habit.completionCount, 1);

      final streak = HabitService.calculateCurrentStreak(habit);
      expect(streak, 1);
    });

    test('User Profile Level, XP, and Rank Title', () {
      final profile = UserProfile(name: 'Test Warrior', xp: 250);
      expect(profile.level, 3);
      expect(profile.xpForNextLevel, 50);
      expect(profile.rankTitle, 'Green Scout');

      final highLevel = UserProfile(name: 'Legend', xp: 950);
      expect(highLevel.rankTitle, 'Earth Guardian 🌍');
    });

    test('Environmental impact calculations', () {
      final impact = EnvironmentalImpactConfig.getCO2Value('transport');
      expect(impact, 2.0);

      final natureImpact = EnvironmentalImpactConfig.getCO2Value('nature');
      expect(natureImpact, 0.5);
    });
  });

  group('Auth Service & Persistence Tests', () {
    test('Registration and Login flow', () async {
      final regResult = await AuthService.register(
        name: 'Alice Eco',
        email: 'alice@eco.org',
        password: 'password123',
        avatarEmoji: '🌿',
      );

      expect(regResult['success'], isTrue);

      final isLoggedIn = await AuthService.isLoggedIn();
      expect(isLoggedIn, isTrue);

      final profile = await DatabaseService.getUserProfile();
      expect(profile.name, 'Alice Eco');
      expect(profile.email, 'alice@eco.org');
      expect(profile.avatarEmoji, '🌿');

      // Duplicate registration detection
      final dupResult = await AuthService.register(
        name: 'Alice Eco',
        email: 'alice@eco.org',
        password: 'password123',
        avatarEmoji: '🌿',
      );
      expect(dupResult['success'], isFalse);
      expect(dupResult['alreadyExists'], isTrue);

      // Test Logout
      await AuthService.logout();
      expect(await AuthService.isLoggedIn(), isFalse);

      // Test Login again
      final loginResult = await AuthService.login(
        email: 'alice@eco.org',
        password: 'password123',
      );
      expect(loginResult['success'], isTrue);
      expect(await AuthService.isLoggedIn(), isTrue);
    });

    test('Onboarding completion persistence', () async {
      expect(await AuthService.isOnboardingCompleted(), isFalse);
      await AuthService.setOnboardingCompleted(true);
      expect(await AuthService.isOnboardingCompleted(), isTrue);
    });

    test('Demo quick login', () async {
      final demoResult = await AuthService.demoLogin();
      expect(demoResult['success'], isTrue);
      expect(await AuthService.isLoggedIn(), isTrue);
    });

    test('Multiple accounts persist and survive app restart simulation', () async {
      // Step 1: Register User A
      final regA = await AuthService.register(
        name: 'User A',
        email: 'user.a@green.com',
        password: 'securePasswordA1',
        avatarEmoji: '🌱',
      );
      expect(regA['success'], isTrue);

      // Step 2: Register User B
      final regB = await AuthService.register(
        name: 'User B',
        email: 'user.b@green.com',
        password: 'securePasswordB2',
        avatarEmoji: '🌳',
      );
      expect(regB['success'], isTrue);

      // Verify passwords in storage are hashed, not plain-text
      final storedAccounts = await DatabaseService.getAllAccounts();
      expect(storedAccounts.length, 2);
      for (final acc in storedAccounts) {
        expect(acc.password, isNot('securePasswordA1'));
        expect(acc.password, isNot('securePasswordB2'));
        expect(acc.password.length, 64); // SHA-256 hex length
      }

      // Step 3: Logout
      await AuthService.logout();
      expect(await AuthService.isLoggedIn(), isFalse);

      // Step 4: Simulate App Restart (fresh login for User A)
      final loginA = await AuthService.login(
        email: 'user.a@green.com',
        password: 'securePasswordA1',
      );
      expect(loginA['success'], isTrue);
      expect(await AuthService.isLoggedIn(), isTrue);
      var currentProfile = await DatabaseService.getUserProfile();
      expect(currentProfile.name, 'User A');

      // Step 5: Logout and Login as User B
      await AuthService.logout();
      final loginB = await AuthService.login(
        email: 'user.b@green.com',
        password: 'securePasswordB2',
      );
      expect(loginB['success'], isTrue);
      expect(await AuthService.isLoggedIn(), isTrue);
      currentProfile = await DatabaseService.getUserProfile();
      expect(currentProfile.name, 'User B');

      // Step 6: Invalid password check
      await AuthService.logout();
      final badLogin = await AuthService.login(
        email: 'user.a@green.com',
        password: 'wrongPassword',
      );
      expect(badLogin['success'], isFalse);
      expect(badLogin['message'], contains('Incorrect password'));
    });
  });

  group('Gamified Achievements Tests', () {
    test('Calculates progress for streak and category achievements', () {
      final now = DateTime.now();
      final todayStr = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

      final habits = [
        Habit(
          id: '1',
          name: 'Save Tap Water',
          description: 'Turn off tap',
          category: 'water',
          icon: 'water_drop',
          frequency: 'Daily',
          createdDate: now,
          completionDates: [todayStr],
          currentStreak: 7,
          longestStreak: 7,
        ),
      ];

      final firstStepAch = AchievementDefinitions.byId('first_step')!;
      final firstStepProgress = AchievementService.getProgressForAchievement(firstStepAch, habits);
      expect(firstStepProgress, 1);

      final streakAch = AchievementDefinitions.byId('7_day_streak')!;
      final streakProgress = AchievementService.getProgressForAchievement(streakAch, habits);
      expect(streakProgress, 7);

      final waterAch = AchievementDefinitions.byId('water_saver')!;
      final waterProgress = AchievementService.getProgressForAchievement(waterAch, habits);
      expect(waterProgress, 1);
    });
  });

  group('Real-Time Features Tests', () {
    test('Saves live eco session, updates XP and records impact in real time', () async {
      final initialProfile = await DatabaseService.getUserProfile();
      expect(initialProfile.xp, 0);

      await DatabaseService.saveEcoSession(
        activityName: 'Zero-Emission Commute',
        durationSeconds: 120,
        co2Saved: 0.070,
        resourceSaved: 15.0,
        resourceUnit: 'kcal',
        xpEarned: 18,
      );

      final updatedProfile = await DatabaseService.getUserProfile();
      expect(updatedProfile.xp, 18);

      final sessions = await DatabaseService.getEcoSessions();
      expect(sessions.length, 1);
      expect(sessions.first['activity'], 'Zero-Emission Commute');
      expect(sessions.first['co2_saved'], 0.070);
      expect(sessions.first['duration'], 120);

      final dailyRecords = await DatabaseService.getDailyRecords();
      expect(dailyRecords.isNotEmpty, isTrue);
      expect(dailyRecords.first['co2_saved'], 0.070);
    });

    test('Tracks daily green quest completion and awards bonus XP', () async {
      final isInitiallyCompleted = await DatabaseService.isQuestCompletedToday();
      expect(isInitiallyCompleted, isFalse);

      await DatabaseService.markQuestCompletedToday();
      final isNowCompleted = await DatabaseService.isQuestCompletedToday();
      expect(isNowCompleted, isTrue);

      final profile = await DatabaseService.getUserProfile();
      expect(profile.xp, 25);
    });
  });
}
