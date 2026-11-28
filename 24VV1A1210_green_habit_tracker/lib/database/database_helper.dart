import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'database_constants.dart';

/// Singleton helper managing SQLite database initialization, foreign keys,
/// schema lifecycle, and cross-platform desktop/mobile support.
class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._internal();
  static Database? _database;
  static bool _ffiInitialized = false;

  DatabaseHelper._internal();

  /// Ensures FFI is initialized when running on Desktop (Windows, macOS, Linux)
  /// or inside unit tests.
  static void ensureFfiInitialized() {
    if (_ffiInitialized) return;
    if (!kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      _ffiInitialized = true;
    }
  }

  /// Returns the singleton SQLite database instance, initializing it if needed.
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    ensureFfiInitialized();

    final dbPath = await getDatabasesPath();
    final path = join(dbPath, DatabaseConstants.databaseName);

    return await openDatabase(
      path,
      version: DatabaseConstants.databaseVersion,
      onConfigure: _onConfigure,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onConfigure(Database db) async {
    // Enforce foreign key constraints
    await db.execute('PRAGMA foreign_keys = ON;');
  }

  Future<void> _onCreate(Database db, int version) async {
    final batch = db.batch();

    batch.execute(DatabaseConstants.createTableUsers);
    batch.execute(DatabaseConstants.createTableUserSettings);
    batch.execute(DatabaseConstants.createTableHabits);
    batch.execute(DatabaseConstants.createTableHabitCompletions);
    batch.execute(DatabaseConstants.createTableUserAchievements);
    batch.execute(DatabaseConstants.createTableEcoSessions);
    batch.execute(DatabaseConstants.createTableDailyRecords);
    batch.execute(DatabaseConstants.createTableDailyQuests);
    batch.execute(DatabaseConstants.createTableAppSession);

    for (final indexSql in DatabaseConstants.createIndexes) {
      batch.execute(indexSql);
    }

    await batch.commit(noResult: true);
    debugPrint('[SQLite] Green Habit Tracker database tables & indexes created successfully.');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    debugPrint('[SQLite] Upgrading database from v$oldVersion to v$newVersion...');
    // Future version migrations handled here cleanly
  }

  /// App Session persistence helpers (stores active user session, onboarding status)
  Future<void> setSessionValue(String key, String value) async {
    final db = await database;
    await db.insert(
      DatabaseConstants.tableAppSession,
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<String?> getSessionValue(String key) async {
    final db = await database;
    final results = await db.query(
      DatabaseConstants.tableAppSession,
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (results.isNotEmpty) {
      return results.first['value'] as String?;
    }
    return null;
  }

  Future<void> removeSessionValue(String key) async {
    final db = await database;
    await db.delete(
      DatabaseConstants.tableAppSession,
      where: 'key = ?',
      whereArgs: [key],
    );
  }

  /// Closes database connection (useful for testing and reset)
  Future<void> close() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }

  /// Clears all tables for data reset while keeping schema intact
  Future<void> clearAllData() async {
    final db = await database;
    final batch = db.batch();
    batch.delete(DatabaseConstants.tableHabitCompletions);
    batch.delete(DatabaseConstants.tableHabits);
    batch.delete(DatabaseConstants.tableUserAchievements);
    batch.delete(DatabaseConstants.tableEcoSessions);
    batch.delete(DatabaseConstants.tableDailyRecords);
    batch.delete(DatabaseConstants.tableDailyQuests);
    batch.delete(DatabaseConstants.tableUserSettings);
    batch.delete(DatabaseConstants.tableUsers);
    batch.delete(DatabaseConstants.tableAppSession);
    await batch.commit(noResult: true);
  }
}
