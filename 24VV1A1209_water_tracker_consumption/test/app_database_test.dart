import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:water_consumption_tracker/database/app_database.dart';
import 'package:water_consumption_tracker/models/user_profile.dart';
import 'package:water_consumption_tracker/repositories/user_repository.dart';

void main() {
  test('database initializes and creates required tables', () async {
    final db = await AppDatabase.instance.database;

    final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' ORDER BY name",
    );

    final names = tables.map((e) => e['name'] as String).toList();

    expect(names, contains('users'));
    expect(names, contains('water_intake'));
    expect(names, contains('user_settings'));
    expect(names, contains('app_state'));
  });

  test('user profile can be inserted and read back', () async {
    final db = await AppDatabase.instance.database;
    await db.delete('users');

    final user = UserProfile(
      id: 1,
      name: 'Aqua User',
      email: 'user@example.com',
      passwordHash: 'hashed',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      age: 29,
      gender: 'female',
      weightKg: 62,
      activityLevel: 'moderate',
      isActive: true,
      onboardingCompleted: true,
    );

    await db.insert('users', user.toMap());
    final result = await db.query('users', where: 'id = ?', whereArgs: [1]);

    expect(result, isNotEmpty);
    expect(result.first['name'], 'Aqua User');
  });

  test('registered user can log in with the same password', () async {
    final repo = UserRepository();
    await AppDatabase.instance.resetDatabase();

    final userId = await repo.createUser(
      UserProfile(
        name: 'Login User',
        email: 'login@example.com',
        passwordHash: 'StrongPass123!',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        onboardingCompleted: false,
      ),
    );

    final user = await repo.login('login@example.com', 'StrongPass123!');

    expect(user, isNotNull);
    expect(user!.id, userId);
    expect(user.email, 'login@example.com');
  });

  test(
    'legacy double-hashed user record can still log in and be normalized',
    () async {
      final db = await AppDatabase.instance.database;
      final repo = UserRepository();
      await db.delete('users');

      const legacyPassword = 'LegacyPass123!';
      final legacyHash = md5
          .convert(
            utf8.encode(md5.convert(utf8.encode(legacyPassword)).toString()),
          )
          .toString();

      final userId = await db.insert('users', {
        'name': 'Legacy User',
        'email': 'legacy@example.com',
        'password_hash': legacyHash,
        'created_at': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
        'is_active': 1,
        'onboarding_completed': 0,
      });

      final user = await repo.login('legacy@example.com', legacyPassword);

      expect(user, isNotNull);
      expect(user!.id, userId);

      final saved = await db.query(
        'users',
        where: 'id = ?',
        whereArgs: [userId],
        limit: 1,
      );
      expect(saved.first['password_hash'], isNot(legacyHash));
      expect(
        saved.first['password_hash'],
        md5.convert(utf8.encode(legacyPassword)).toString(),
      );
    },
  );
}
