import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart' as sqflite;
import 'package:sqflite_common_ffi/sqflite_ffi.dart' as sqflite_ffi;
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart' as sqflite_ffi_web;

class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();

  static sqflite.Database? _database;

  Future<sqflite.Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<sqflite.Database> _initDatabase() async {
    if (kIsWeb) {
      sqflite.databaseFactory = sqflite_ffi_web.databaseFactoryFfiWeb;
    } else {
      sqflite_ffi.sqfliteFfiInit();
      sqflite.databaseFactory = sqflite_ffi.databaseFactoryFfi;
    }

    final databasesPath = await sqflite.getDatabasesPath();
    final path = kIsWeb
        ? 'water_tracker.db'
        : join(databasesPath, 'water_tracker.db');

    return sqflite.openDatabase(path, version: 1, onCreate: _onCreate);
  }

  Future<void> _onCreate(sqflite.Database db, int version) async {
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE,
        password_hash TEXT NOT NULL,
        age INTEGER,
        gender TEXT,
        weight_kg REAL,
        activity_level TEXT,
        is_active INTEGER NOT NULL DEFAULT 1,
        onboarding_completed INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE user_settings (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL UNIQUE,
        daily_goal_ml INTEGER NOT NULL DEFAULT 2500,
        reminder_enabled INTEGER NOT NULL DEFAULT 0,
        reminder_start_time TEXT,
        reminder_end_time TEXT,
        reminder_interval_minutes INTEGER NOT NULL DEFAULT 90,
        theme_mode TEXT NOT NULL DEFAULT 'system',
        measurement_unit TEXT NOT NULL DEFAULT 'ml',
        sound_enabled INTEGER NOT NULL DEFAULT 1,
        vibration_enabled INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE water_intake (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        amount_ml INTEGER NOT NULL,
        consumed_at TEXT NOT NULL,
        created_at TEXT NOT NULL,
        note TEXT,
        FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE app_state (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');

    await db.insert('app_state', {'key': 'onboarding_completed', 'value': '0'});
  }

  Future<void> resetDatabase() async {
    final db = await database;
    await db.delete('water_intake');
    await db.delete('user_settings');
    await db.delete('users');
    await db.update(
      'app_state',
      {'value': '0'},
      where: 'key = ?',
      whereArgs: ['onboarding_completed'],
    );
  }
}
