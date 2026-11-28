import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._internal();

  static Database? _database;

  DatabaseHelper._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;

    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    if (kIsWeb) {
      databaseFactory = databaseFactoryFfiWeb;

      return await databaseFactory.openDatabase(
        'eco_challenge.db',
        options: OpenDatabaseOptions(
          version: 2,
          onCreate: _createDatabase,
          onUpgrade: _upgradeDatabase,
        ),
      );
    }

    final databasePath = await getDatabasesPath();
    final dbPath = join(databasePath, 'eco_challenge.db');

    return await openDatabase(
      dbPath,
      version: 2,
      onCreate: _createDatabase,
      onUpgrade: _upgradeDatabase,
    );
  }

  Future<void> _createDatabase(
    Database db,
    int version,
  ) async {
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE,
        password TEXT NOT NULL,
        ecoPoints INTEGER NOT NULL DEFAULT 0,
        completedChallenges INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await _createChallengesTable(db);
  }

  Future<void> _upgradeDatabase(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      await _createChallengesTable(db);
    }
  }

  Future<void> _createChallengesTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS completed_challenges (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        userId INTEGER NOT NULL,
        challengeId TEXT NOT NULL,
        challengeName TEXT NOT NULL,
        points INTEGER NOT NULL,
        completedAt TEXT NOT NULL,
        UNIQUE(userId, challengeId)
      )
    ''');
  }

  // REGISTER USER

  Future<int> registerUser({
    required String name,
    required String email,
    required String password,
  }) async {
    final db = await database;

    return await db.insert(
      'users',
      {
        'name': name,
        'email': email,
        'password': password,
        'ecoPoints': 0,
        'completedChallenges': 0,
      },
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  // LOGIN USER

  Future<Map<String, dynamic>?> loginUser({
    required String email,
    required String password,
  }) async {
    final db = await database;

    final result = await db.query(
      'users',
      where: 'email = ? AND password = ?',
      whereArgs: [email, password],
      limit: 1,
    );

    return result.isNotEmpty ? result.first : null;
  }

  // GET USER

  Future<Map<String, dynamic>?> getUserByEmail(
    String email,
  ) async {
    final db = await database;

    final result = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: [email],
      limit: 1,
    );

    return result.isNotEmpty ? result.first : null;
  }

  // COMPLETE CHALLENGE

  Future<bool> completeChallenge({
    required int userId,
    required String challengeId,
    required String challengeName,
    required int points,
  }) async {
    final db = await database;

    return await db.transaction((txn) async {
      final existing = await txn.query(
        'completed_challenges',
        where: 'userId = ? AND challengeId = ?',
        whereArgs: [userId, challengeId],
        limit: 1,
      );

      if (existing.isNotEmpty) {
        return false;
      }

      await txn.insert(
        'completed_challenges',
        {
          'userId': userId,
          'challengeId': challengeId,
          'challengeName': challengeName,
          'points': points,
          'completedAt': DateTime.now().toIso8601String(),
        },
      );

      final user = await txn.query(
        'users',
        columns: [
          'ecoPoints',
          'completedChallenges',
        ],
        where: 'id = ?',
        whereArgs: [userId],
        limit: 1,
      );

      if (user.isEmpty) {
        throw Exception('User not found');
      }

      final currentPoints =
          (user.first['ecoPoints'] as num).toInt();

      final currentChallenges =
          (user.first['completedChallenges'] as num).toInt();

      await txn.update(
        'users',
        {
          'ecoPoints': currentPoints + points,
          'completedChallenges': currentChallenges + 1,
        },
        where: 'id = ?',
        whereArgs: [userId],
      );

      return true;
    });
  }

  // GET COMPLETED CHALLENGES

  Future<List<Map<String, dynamic>>> getCompletedChallenges(
    int userId,
  ) async {
    final db = await database;

    return await db.query(
      'completed_challenges',
      where: 'userId = ?',
      whereArgs: [userId],
      orderBy: 'completedAt DESC',
    );
  }

  // UPDATE USER PROGRESS

  Future<int> updateUserProgress({
    required int userId,
    required int ecoPoints,
    required int completedChallenges,
  }) async {
    final db = await database;

    return await db.update(
      'users',
      {
        'ecoPoints': ecoPoints,
        'completedChallenges': completedChallenges,
      },
      where: 'id = ?',
      whereArgs: [userId],
    );
  }

  // GET LEADERBOARD

  Future<List<Map<String, dynamic>>> getLeaderboard() async {
    final db = await database;

    return await db.query(
      'users',
      columns: [
        'id',
        'name',
        'ecoPoints',
        'completedChallenges',
      ],
      orderBy: 'ecoPoints DESC, completedChallenges DESC',
    );
  }
}