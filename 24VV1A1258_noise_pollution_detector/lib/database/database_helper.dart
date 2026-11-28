import 'dart:convert';
import 'dart:math';

import 'package:path/path.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../models/noise_measurement.dart';
import '../utils/app_constants.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._internal();

  static Database? _database;
  static const _uuid = Uuid();
  static const String _fallbackPrefsKey = 'noiseguard_local_measurements';

  bool _useFallback = false;
  final List<NoiseMeasurement> _fallbackStore = [];
  int _nextLocalId = 1;
  bool _fallbackLoaded = false;

  DatabaseHelper._internal();

  Future<Database?> get database async {
    if (_useFallback) return null;
    if (_database != null) {
      return _database!;
    }
    try {
      _database = await _initDatabase();
      return _database;
    } catch (_) {
      _useFallback = true;
      await _ensureFallbackLoaded();
      return null;
    }
  }

  Future<void> _ensureFallbackLoaded() async {
    if (_fallbackLoaded) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_fallbackPrefsKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as List<dynamic>;
        _fallbackStore.clear();
        for (final item in decoded) {
          if (item is Map<String, dynamic>) {
            final m = NoiseMeasurement.fromLocalMap(item);
            _fallbackStore.add(m);
            if (m.id != null && m.id! >= _nextLocalId) {
              _nextLocalId = m.id! + 1;
            }
          }
        }
      }
    } catch (_) {}
    _fallbackLoaded = true;
  }

  Future<void> _saveFallbackToPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = _fallbackStore.map((m) => m.toLocalMap()).toList();
      await prefs.setString(_fallbackPrefsKey, jsonEncode(list));
    } catch (_) {}
  }

  Future<Database> _initDatabase() async {
    final databasePath = await getDatabasesPath();
    final path = join(databasePath, AppConstants.databaseName);
    return openDatabase(
      path,
      version: 2,
      onCreate: _createDatabase,
      onUpgrade: _upgradeDatabase,
    );
  }

  Future<void> _createDatabase(Database db, int version) async {
    await db.execute('''
      CREATE TABLE ${AppConstants.measurementsTable} (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        remote_id INTEGER,
        client_id TEXT NOT NULL,
        decibel REAL NOT NULL,
        noise_level TEXT NOT NULL,
        timestamp TEXT NOT NULL,
        duration INTEGER,
        latitude REAL,
        longitude REAL,
        location_name TEXT,
        synced INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await db.execute(
      'CREATE UNIQUE INDEX IF NOT EXISTS idx_measurements_client_id ON ${AppConstants.measurementsTable}(client_id)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_measurements_timestamp ON ${AppConstants.measurementsTable}(timestamp DESC)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_measurements_synced ON ${AppConstants.measurementsTable}(synced)',
    );
  }

  Future<void> _upgradeDatabase(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      final columns = <String>[
        'remote_id INTEGER',
        'client_id TEXT',
        'latitude REAL',
        'longitude REAL',
        'location_name TEXT',
        'synced INTEGER NOT NULL DEFAULT 0',
      ];

      for (final column in columns) {
        try {
          await db.execute(
            'ALTER TABLE ${AppConstants.measurementsTable} ADD COLUMN $column',
          );
        } catch (_) {}
      }

      final rows = await db.query(
        AppConstants.measurementsTable,
        columns: ['id'],
      );
      for (final row in rows) {
        final id = row['id'];
        final clientId =
            'local-$id-${DateTime.now().millisecondsSinceEpoch}-${Random().nextInt(9999)}';
        await db.update(
          AppConstants.measurementsTable,
          {'client_id': clientId, 'synced': 0},
          where: 'id = ? AND (client_id IS NULL OR client_id = "")',
          whereArgs: [id],
        );
      }
    }
  }

  Future<NoiseMeasurement> insertMeasurement(
    NoiseMeasurement measurement,
  ) async {
    final clientId = measurement.clientId.isEmpty
        ? _uuid.v4()
        : measurement.clientId;

    try {
      final db = await database;
      if (db != null) {
        final map = measurement
            .copyWith(clientId: clientId, synced: measurement.synced)
            .toLocalMap(includeId: false);

        final id = await db.insert(
          AppConstants.measurementsTable,
          map,
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );

        if (id != -1) {
          return measurement.copyWith(id: id, clientId: clientId);
        }

        final existing = await db.query(
          AppConstants.measurementsTable,
          where: 'client_id = ?',
          whereArgs: [clientId],
          limit: 1,
        );

        if (existing.isNotEmpty) {
          return NoiseMeasurement.fromLocalMap(existing.first);
        }
      }
    } catch (_) {
      _useFallback = true;
    }

    // Fallback store
    await _ensureFallbackLoaded();
    final newId = _nextLocalId++;
    final saved = measurement.copyWith(id: newId, clientId: clientId);
    _fallbackStore.insert(0, saved);
    await _saveFallbackToPrefs();
    return saved;
  }

  Future<int> upsertFromServer(NoiseMeasurement measurement) async {
    final clientId = measurement.clientId;
    if (clientId.isEmpty) return 0;

    try {
      final db = await database;
      if (db != null) {
        final existing = await db.query(
          AppConstants.measurementsTable,
          where: 'client_id = ?',
          whereArgs: [clientId],
          limit: 1,
        );

        final map =
            measurement.copyWith(synced: true).toLocalMap(includeId: false);

        if (existing.isNotEmpty) {
          final localId = existing.first['id'] as int;
          return db.update(
            AppConstants.measurementsTable,
            map,
            where: 'id = ?',
            whereArgs: [localId],
          );
        }

        return db.insert(AppConstants.measurementsTable, map);
      }
    } catch (_) {
      _useFallback = true;
    }

    await _ensureFallbackLoaded();
    final idx = _fallbackStore.indexWhere((m) => m.clientId == clientId);
    final syncedItem = measurement.copyWith(synced: true);
    if (idx >= 0) {
      _fallbackStore[idx] = syncedItem.copyWith(id: _fallbackStore[idx].id);
    } else {
      _fallbackStore.insert(
        0,
        syncedItem.copyWith(id: _nextLocalId++),
      );
    }
    await _saveFallbackToPrefs();
    return 1;
  }

  Future<List<NoiseMeasurement>> getMeasurements({
    bool unsyncedOnly = false,
  }) async {
    try {
      final db = await database;
      if (db != null) {
        final result = await db.query(
          AppConstants.measurementsTable,
          where: unsyncedOnly ? 'synced = 0' : null,
          orderBy: 'timestamp DESC, id DESC',
        );
        return result.map(NoiseMeasurement.fromLocalMap).toList();
      }
    } catch (_) {
      _useFallback = true;
    }

    await _ensureFallbackLoaded();
    final filtered = unsyncedOnly
        ? _fallbackStore.where((m) => !m.synced).toList()
        : List<NoiseMeasurement>.from(_fallbackStore);
    filtered.sort((a, b) => b.dateTime.compareTo(a.dateTime));
    return filtered;
  }

  Future<int> markSynced(String clientId, int remoteId) async {
    try {
      final db = await database;
      if (db != null) {
        return db.update(
          AppConstants.measurementsTable,
          {'synced': 1, 'remote_id': remoteId},
          where: 'client_id = ?',
          whereArgs: [clientId],
        );
      }
    } catch (_) {
      _useFallback = true;
    }

    await _ensureFallbackLoaded();
    final idx = _fallbackStore.indexWhere((m) => m.clientId == clientId);
    if (idx >= 0) {
      _fallbackStore[idx] =
          _fallbackStore[idx].copyWith(synced: true, remoteId: remoteId);
      await _saveFallbackToPrefs();
      return 1;
    }
    return 0;
  }

  Future<int> updateLocal(NoiseMeasurement measurement) async {
    final id = measurement.id;
    if (id == null) return 0;

    try {
      final db = await database;
      if (db != null) {
        return db.update(
          AppConstants.measurementsTable,
          measurement.toLocalMap(includeId: false)..['synced'] = 0,
          where: 'id = ?',
          whereArgs: [id],
        );
      }
    } catch (_) {
      _useFallback = true;
    }

    await _ensureFallbackLoaded();
    final idx = _fallbackStore.indexWhere((m) => m.id == id);
    if (idx >= 0) {
      _fallbackStore[idx] = measurement.copyWith(synced: false);
      await _saveFallbackToPrefs();
      return 1;
    }
    return 0;
  }

  Future<int> deleteMeasurement(int id) async {
    try {
      final db = await database;
      if (db != null) {
        return db.delete(
          AppConstants.measurementsTable,
          where: 'id = ?',
          whereArgs: [id],
        );
      }
    } catch (_) {
      _useFallback = true;
    }

    await _ensureFallbackLoaded();
    final countBefore = _fallbackStore.length;
    _fallbackStore.removeWhere((m) => m.id == id);
    await _saveFallbackToPrefs();
    return countBefore - _fallbackStore.length;
  }

  Future<int> deleteByClientId(String clientId) async {
    try {
      final db = await database;
      if (db != null) {
        return db.delete(
          AppConstants.measurementsTable,
          where: 'client_id = ?',
          whereArgs: [clientId],
        );
      }
    } catch (_) {
      _useFallback = true;
    }

    await _ensureFallbackLoaded();
    final countBefore = _fallbackStore.length;
    _fallbackStore.removeWhere((m) => m.clientId == clientId);
    await _saveFallbackToPrefs();
    return countBefore - _fallbackStore.length;
  }

  Future<int> deleteAllMeasurements() async {
    try {
      final db = await database;
      if (db != null) {
        return db.delete(AppConstants.measurementsTable);
      }
    } catch (_) {
      _useFallback = true;
    }

    await _ensureFallbackLoaded();
    final count = _fallbackStore.length;
    _fallbackStore.clear();
    await _saveFallbackToPrefs();
    return count;
  }

  Future<double> getAverageDecibel() async {
    try {
      final db = await database;
      if (db != null) {
        final result = await db.rawQuery(
          'SELECT AVG(decibel) AS average FROM ${AppConstants.measurementsTable}',
        );
        final average = result.first['average'];
        if (average == null) return 0.0;
        return (average as num).toDouble();
      }
    } catch (_) {
      _useFallback = true;
    }

    await _ensureFallbackLoaded();
    if (_fallbackStore.isEmpty) return 0.0;
    final sum = _fallbackStore.fold(0.0, (acc, m) => acc + m.decibel);
    return sum / _fallbackStore.length;
  }

  Future<double> getMaximumDecibel() async {
    try {
      final db = await database;
      if (db != null) {
        final result = await db.rawQuery(
          'SELECT MAX(decibel) AS maximum FROM ${AppConstants.measurementsTable}',
        );
        final maximum = result.first['maximum'];
        if (maximum == null) return 0.0;
        return (maximum as num).toDouble();
      }
    } catch (_) {
      _useFallback = true;
    }

    await _ensureFallbackLoaded();
    if (_fallbackStore.isEmpty) return 0.0;
    return _fallbackStore.fold<double>(
      0.0,
      (double max, m) => m.decibel > max ? m.decibel : max,
    );
  }

  Future<double> getMinimumDecibel() async {
    try {
      final db = await database;
      if (db != null) {
        final result = await db.rawQuery(
          'SELECT MIN(decibel) AS minimum FROM ${AppConstants.measurementsTable}',
        );
        final minimum = result.first['minimum'];
        if (minimum == null) return 0.0;
        return (minimum as num).toDouble();
      }
    } catch (_) {
      _useFallback = true;
    }

    await _ensureFallbackLoaded();
    if (_fallbackStore.isEmpty) return 0.0;
    return _fallbackStore.fold<double>(
      999.0,
      (double min, m) => m.decibel < min ? m.decibel : min,
    );
  }

  Future<int> getUnsyncedCount() async {
    try {
      final db = await database;
      if (db != null) {
        final result = await db.rawQuery(
          'SELECT COUNT(*) AS c FROM ${AppConstants.measurementsTable} WHERE synced = 0',
        );
        final count = result.first['c'];
        if (count == null) return 0;
        return count is int ? count : int.tryParse(count.toString()) ?? 0;
      }
    } catch (_) {
      _useFallback = true;
    }

    await _ensureFallbackLoaded();
    return _fallbackStore.where((m) => !m.synced).length;
  }
}
