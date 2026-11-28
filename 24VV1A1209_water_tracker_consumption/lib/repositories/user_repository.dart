import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:sqflite/sqflite.dart';

import '../database/app_database.dart';
import '../models/user_profile.dart';

class UserRepository {
  final AppDatabase _database = AppDatabase.instance;

  Future<Database> get _db async => _database.database;

  Future<UserProfile?> getActiveUser() async {
    final db = await _db;
    final rows = await db.query(
      'users',
      where: 'is_active = ?',
      whereArgs: [1],
      orderBy: 'updated_at DESC',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return UserProfile.fromMap(rows.first);
  }

  Future<UserProfile?> login(String email, String password) async {
    final db = await _db;
    final normalizedEmail = email.trim();
    final candidateHashes = {
      _hashPassword(password),
      _hashPassword(_hashPassword(password)),
    };

    final rows = await db.query(
      'users',
      where: 'LOWER(email) = LOWER(?)',
      whereArgs: [normalizedEmail],
      limit: 1,
    );

    if (rows.isEmpty) return null;

    final user = UserProfile.fromMap(rows.first);
    final storedHash = (rows.first['password_hash'] as String?) ?? '';

    if (!candidateHashes.contains(storedHash)) {
      return null;
    }

    if (storedHash != _hashPassword(password)) {
      await db.update(
        'users',
        {'password_hash': _hashPassword(password)},
        where: 'id = ?',
        whereArgs: [user.id],
      );
    }

    await setActiveUser(user.id!);
    return user;
  }

  Future<int> createUser(UserProfile user) async {
    final db = await _db;
    final hashedUser = UserProfile(
      name: user.name,
      email: user.email.trim(),
      passwordHash: _normalizePasswordHash(user.passwordHash),
      createdAt: user.createdAt,
      updatedAt: user.updatedAt,
      age: user.age,
      gender: user.gender,
      weightKg: user.weightKg,
      activityLevel: user.activityLevel,
      isActive: true,
      onboardingCompleted: user.onboardingCompleted,
    );
    final id = await db.insert('users', hashedUser.toMap());
    await setActiveUser(id);
    return id;
  }

  Future<void> setActiveUser(int userId) async {
    final db = await _db;
    await db.update('users', {'is_active': 0});
    await db.update(
      'users',
      {'is_active': 1, 'updated_at': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [userId],
    );
  }

  Future<void> updateUser(UserProfile user) async {
    final db = await _db;
    if (user.id == null) return;
    await db.update(
      'users',
      user.toMap(),
      where: 'id = ?',
      whereArgs: [user.id],
    );
  }

  Future<void> logout() async {
    final db = await _db;
    await db.update('users', {
      'is_active': 0,
      'updated_at': DateTime.now().toIso8601String(),
    });
  }

  Future<void> deleteUser(int userId) async {
    final db = await _db;
    await db.delete('users', where: 'id = ?', whereArgs: [userId]);
  }

  Future<bool> emailExists(String email) async {
    final db = await _db;
    final rows = await db.query(
      'users',
      where: 'LOWER(email) = LOWER(?)',
      whereArgs: [email.trim()],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  String _normalizePasswordHash(String passwordHash) {
    final value = passwordHash.trim();
    if (value.isEmpty) return value;
    if (_isMd5Hash(value)) return value;
    return _hashPassword(value);
  }

  bool _isMd5Hash(String value) {
    return RegExp(r'^[a-fA-F0-9]{32}$').hasMatch(value);
  }

  String _hashPassword(String password) {
    return md5.convert(utf8.encode(password)).toString();
  }
}
