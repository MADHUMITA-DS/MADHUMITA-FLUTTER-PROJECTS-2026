import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';
import '../database/database_constants.dart';
import '../database/database_helper.dart';
import '../models/models.dart';
import 'habit_repository.dart';

/// Repository handling User accounts, authentication, session persistence,
/// and XP leveling in SQLite.
class UserRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  final HabitRepository _habitRepo = HabitRepository();
  static const _uuid = Uuid();

  static const String sessionUserKey = 'active_user_id';
  static const String onboardingKey = 'onboarding_completed';

  /// Hash password with SHA-256 and salt
  static String hashPassword(String password) {
    const salt = 'green_habit_tracker_salt_2026_';
    final bytes = utf8.encode(salt + password.trim());
    return sha256.convert(bytes).toString();
  }

  /// Register a new user in SQLite
  Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
    String avatarEmoji = '🌱',
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final cleanName = name.trim();
    final cleanPassword = password.trim();

    if (cleanEmail.isEmpty || !cleanEmail.contains('@')) {
      return {'success': false, 'alreadyExists': false, 'message': 'Please enter a valid email address'};
    }
    if (cleanPassword.length < 6) {
      return {'success': false, 'alreadyExists': false, 'message': 'Password must be at least 6 characters'};
    }
    if (cleanName.isEmpty) {
      return {'success': false, 'alreadyExists': false, 'message': 'Please enter your name'};
    }

    final db = await _dbHelper.database;

    // Check if user email already exists
    final existing = await db.query(
      DatabaseConstants.tableUsers,
      where: 'email = ?',
      whereArgs: [cleanEmail],
      limit: 1,
    );

    if (existing.isNotEmpty) {
      return {
        'success': false,
        'alreadyExists': true,
        'message': 'An account with this email already exists. Switched to Sign In.',
      };
    }

    final userId = _uuid.v4();
    final now = DateTime.now();
    final newUser = UserAccount(
      id: userId,
      email: cleanEmail,
      name: cleanName,
      passwordHash: hashPassword(cleanPassword),
      avatarEmoji: avatarEmoji,
      xp: 0,
      createdAt: now,
    );

    await db.transaction((txn) async {
      await txn.insert(DatabaseConstants.tableUsers, newUser.toMap());

      // Create default settings for this user
      await txn.insert(DatabaseConstants.tableUserSettings, {
        'user_id': userId,
        'dark_mode_enabled': 0,
        'notifications_enabled': 1,
        'daily_goal': 5,
        'sound_enabled': 1,
        'vibration_enabled': 1,
        'updated_at': now.toIso8601String(),
      });
    });

    // Seed default habits
    await _habitRepo.seedDefaultHabits(userId);

    // Save active session
    await _dbHelper.setSessionValue(sessionUserKey, userId);
    await _dbHelper.setSessionValue(onboardingKey, 'true');

    return {
      'success': true,
      'alreadyExists': false,
      'message': 'Welcome to Green Habit Tracker, $cleanName!',
      'user': newUser,
    };
  }

  /// Login with email and password
  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final cleanPassword = password.trim();

    if (cleanEmail.isEmpty || cleanPassword.isEmpty) {
      return {'success': false, 'message': 'Please enter both email and password'};
    }

    final db = await _dbHelper.database;
    final rows = await db.query(
      DatabaseConstants.tableUsers,
      where: 'email = ?',
      whereArgs: [cleanEmail],
      limit: 1,
    );

    if (rows.isEmpty) {
      return {
        'success': false,
        'message': 'No account found with this email. Please switch to Create Account.',
      };
    }

    final user = UserAccount.fromMap(rows.first);
    final inputHash = hashPassword(cleanPassword);

    if (user.passwordHash != inputHash) {
      return {'success': false, 'message': 'Incorrect password. Please try again.'};
    }

    // Set session in SQLite
    await _dbHelper.setSessionValue(sessionUserKey, user.id);
    await _dbHelper.setSessionValue(onboardingKey, 'true');

    // Make sure user has habits
    await _habitRepo.seedDefaultHabits(user.id);

    return {
      'success': true,
      'message': 'Welcome back, ${user.name}!',
      'user': user,
    };
  }

  /// Quick 1-tap demo sign-in for effortless user evaluation
  Future<Map<String, dynamic>> demoLogin() async {
    const demoEmail = 'demo@greenhabit.app';
    const demoName = 'Eco Ambassador';

    final db = await _dbHelper.database;
    final existing = await db.query(
      DatabaseConstants.tableUsers,
      where: 'email = ?',
      whereArgs: [demoEmail],
      limit: 1,
    );

    String userId;
    if (existing.isNotEmpty) {
      userId = existing.first['id'] as String;
    } else {
      userId = _uuid.v4();
      final now = DateTime.now();
      final demoUser = UserAccount(
        id: userId,
        email: demoEmail,
        name: demoName,
        passwordHash: hashPassword('demo1234'),
        avatarEmoji: '🌱',
        xp: 150,
        createdAt: now,
      );

      await db.transaction((txn) async {
        await txn.insert(DatabaseConstants.tableUsers, demoUser.toMap());
        await txn.insert(DatabaseConstants.tableUserSettings, {
          'user_id': userId,
          'dark_mode_enabled': 0,
          'notifications_enabled': 1,
          'daily_goal': 5,
          'sound_enabled': 1,
          'vibration_enabled': 1,
          'updated_at': now.toIso8601String(),
        });
      });
    }

    await _habitRepo.seedDefaultHabits(userId);
    await _dbHelper.setSessionValue(sessionUserKey, userId);
    await _dbHelper.setSessionValue(onboardingKey, 'true');

    return {
      'success': true,
      'message': 'Signed in as Eco Ambassador Demo!',
    };
  }

  /// Check whether an active user session exists
  Future<bool> isLoggedIn() async {
    final activeId = await _dbHelper.getSessionValue(sessionUserKey);
    if (activeId == null || activeId.isEmpty) return false;

    final db = await _dbHelper.database;
    final count = Sqflite.firstIntValue(await db.rawQuery(
      'SELECT COUNT(*) FROM ${DatabaseConstants.tableUsers} WHERE id = ?',
      [activeId],
    ));
    return (count ?? 0) > 0;
  }

  /// Get current session user ID
  Future<String?> getActiveUserId() async {
    return await _dbHelper.getSessionValue(sessionUserKey);
  }

  /// Get current user profile with real SQLite XP and unlocked achievements
  Future<UserProfile?> getActiveUserProfile() async {
    final userId = await getActiveUserId();
    if (userId == null) return null;

    final db = await _dbHelper.database;
    final rows = await db.query(
      DatabaseConstants.tableUsers,
      where: 'id = ?',
      whereArgs: [userId],
      limit: 1,
    );

    if (rows.isEmpty) return null;
    final user = UserAccount.fromMap(rows.first);

    // Get unlocked achievements
    final achRows = await db.query(
      DatabaseConstants.tableUserAchievements,
      columns: ['achievement_id'],
      where: 'user_id = ? AND unlocked = 1',
      whereArgs: [userId],
    );
    final unlockedIds = achRows.map((r) => r['achievement_id'] as String).toList();

    final onboardingDone = (await _dbHelper.getSessionValue(onboardingKey)) == 'true';

    return UserProfile.fromUser(user, achievements: unlockedIds, onboarding: onboardingDone);
  }

  /// Update user profile details
  Future<void> updateProfile({required String name, required String avatarEmoji}) async {
    final userId = await getActiveUserId();
    if (userId == null) return;

    final db = await _dbHelper.database;
    await db.update(
      DatabaseConstants.tableUsers,
      {
        'name': name.trim(),
        'avatar_emoji': avatarEmoji,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [userId],
    );
  }

  /// Award XP to active user
  Future<void> addXP(int amount) async {
    final userId = await getActiveUserId();
    if (userId == null) return;

    final db = await _dbHelper.database;
    await db.rawUpdate(
      'UPDATE ${DatabaseConstants.tableUsers} SET xp = xp + ?, updated_at = ? WHERE id = ?',
      [amount, DateTime.now().toIso8601String(), userId],
    );
  }

  /// Sign out active user
  Future<void> logout() async {
    await _dbHelper.removeSessionValue(sessionUserKey);
  }

  /// Check onboarding completion
  Future<bool> isOnboardingCompleted() async {
    final val = await _dbHelper.getSessionValue(onboardingKey);
    return val == 'true';
  }

  /// Set onboarding completed
  Future<void> setOnboardingCompleted(bool completed) async {
    await _dbHelper.setSessionValue(onboardingKey, completed ? 'true' : 'false');
  }
}
