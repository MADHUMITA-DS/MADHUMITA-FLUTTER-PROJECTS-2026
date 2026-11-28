import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/booking.dart';
import '../models/chat.dart';
import '../models/location_selection.dart';
import '../models/ride.dart';
import '../models/user.dart';
import '../services/session_controller.dart';

class DatabaseHelper {
  DatabaseHelper._();

  static final DatabaseHelper instance = DatabaseHelper._();
  static const _databaseName = 'rideshare.db';
  static const _databaseVersion = 11;
  static const _passwordIterations = 120000;
  static const tableRides = 'rides';
  static const tableBookings = 'bookings';
  static const tableUsers = 'users';
  static const tableVehicles = 'vehicles';
  static const tablePayments = 'payment_methods';
  static const tableNotificationPreferences = 'notification_preferences';
  static const tableSessions = 'sessions';
  static const tableSupportRequests = 'support_requests';
  static const tableConversations = 'conversations';
  static const tableMessages = 'messages';
  static const tableRideSearchState = 'ride_search_state';

  Database? _database;
  Future<Database>? _databaseFuture;
  String? _testDatabasePath;

  Future<Database> get database => initializeDatabase();

  Future<void> configureDatabasePathForTesting(String path) async {
    final currentDatabase = _database;
    if (currentDatabase != null) await currentDatabase.close();
    _database = null;
    _databaseFuture = null;
    _testDatabasePath = path;
  }

  Future<Database> initializeDatabase() {
    if (_database != null) return Future.value(_database!);
    final existingFuture = _databaseFuture;
    if (existingFuture != null) return existingFuture;

    final future = _openDatabase().timeout(
      const Duration(seconds: 20),
      onTimeout: () =>
          throw TimeoutException('Database initialization timed out.'),
    );
    _databaseFuture = future;
    return future;
  }

  Future<Database> _openDatabase() async {
    try {
      final databasesPath = await getDatabasesPath();
      final path = _testDatabasePath ?? join(databasesPath, _databaseName);
      final database = await openDatabase(
        path,
        version: _databaseVersion,
        onConfigure: (database) async {
          await database.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: (database, version) async {
          await _createRidesTable(database);
          await _insertDemoRides(database);
          await _createBookingsTable(database);
          await _createUsersTable(database);
          await _createLocalSettingsTables(database);
          await _createSupportRequestsTable(database);
          await _createSessionsTable(database);
          await _createChatTables(database);
          await _createRideSearchStateTable(database);
        },
        onUpgrade: (database, oldVersion, newVersion) async {
          if (oldVersion < 2) {
            final rows = await database.query(tableRides, limit: 1);
            if (rows.isEmpty) {
              await _insertDemoRides(database);
            }
          }
          if (oldVersion < 3) {
            await _createBookingsTable(database);
          }
          if (oldVersion < 4) {
            await _addColumnIfMissing(
              database,
              tableRides,
              'userId',
              "TEXT NOT NULL DEFAULT 'demo-driver'",
            );
            await _createUsersTable(database);
          }
          if (oldVersion < 5) {
            await _createLocalSettingsTables(database);
          }
          if (oldVersion < 6) {
            await _addColumnIfMissing(
              database,
              tableUsers,
              'password',
              "TEXT NOT NULL DEFAULT ''",
            );
            await _createSessionsTable(database);
          }
          if (oldVersion < 7) {
            await _migratePasswords(database);
          }
          if (oldVersion < 8) {
            await _createSupportRequestsTable(database);
          }
          if (oldVersion < 9) {
            await _addColumnIfMissing(
              database,
              tableUsers,
              'password_scheme',
              "TEXT NOT NULL DEFAULT 'sha256-v1'",
            );
          }
          if (oldVersion < 10) {
            await _createChatTables(database);
          }
          if (oldVersion < 11) {
            await _addColumnIfMissing(
              database,
              tableRides,
              'fromLatitude',
              'REAL',
            );
            await _addColumnIfMissing(
              database,
              tableRides,
              'fromLongitude',
              'REAL',
            );
            await _addColumnIfMissing(
              database,
              tableRides,
              'toLatitude',
              'REAL',
            );
            await _addColumnIfMissing(
              database,
              tableRides,
              'toLongitude',
              'REAL',
            );
            await _createRideSearchStateTable(database);
          }
        },
      );
      _database = database;
      return database;
    } catch (_) {
      _databaseFuture = null;
      rethrow;
    }
  }

  Future<void> _createBookingsTable(Database database) async {
    await database.execute('''
      CREATE TABLE IF NOT EXISTS $tableBookings (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        ride_id INTEGER NOT NULL,
        user_id TEXT NOT NULL,
        seats_booked INTEGER NOT NULL CHECK (seats_booked > 0),
        total_price REAL NOT NULL CHECK (total_price >= 0),
        status TEXT NOT NULL,
        created_at TEXT NOT NULL,
        FOREIGN KEY (ride_id) REFERENCES $tableRides (id)
      )
    ''');
  }

  Future<void> _createUsersTable(Database database) async {
    await database.execute('''
      CREATE TABLE IF NOT EXISTS $tableUsers (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        email TEXT NOT NULL,
        phone TEXT NOT NULL DEFAULT '',
        password TEXT NOT NULL DEFAULT '',
        password_hash TEXT,
        password_salt TEXT,
        password_scheme TEXT NOT NULL DEFAULT 'pbkdf2-sha256-v1'
      )
    ''');
  }

  Future<void> _migratePasswords(Database database) async {
    await _addColumnIfMissing(database, tableUsers, 'password_hash', 'TEXT');
    await _addColumnIfMissing(database, tableUsers, 'password_salt', 'TEXT');
    final users = await database.query(tableUsers, columns: ['id', 'password']);
    for (final user in users) {
      final password = user['password'] as String?;
      if (password == null || password.isEmpty) continue;
      final salt = _newSalt();
      await database.update(
        tableUsers,
        {
          'password': '',
          'password_hash': _legacyHashPassword(password, salt),
          'password_salt': salt,
        },
        where: 'id = ?',
        whereArgs: [user['id']],
      );
    }
  }

  String _newSalt() => base64Url.encode(
    List<int>.generate(16, (_) => Random.secure().nextInt(256)),
  );

  String _legacyHashPassword(String password, String salt) =>
      sha256.convert(utf8.encode('$salt:$password')).toString();

  Future<String> _hashPassword(String password, String salt) async {
    final hmac = Hmac(sha256, utf8.encode(password));
    final saltBytes = base64Url.decode(salt);
    final firstBlock = Uint8List(saltBytes.length + 4)
      ..setRange(0, saltBytes.length, saltBytes)
      ..[saltBytes.length + 3] = 1;
    var u = hmac.convert(firstBlock).bytes;
    final derivedKey = Uint8List.fromList(u);
    for (var iteration = 1; iteration < _passwordIterations; iteration++) {
      u = hmac.convert(u).bytes;
      for (var index = 0; index < derivedKey.length; index++) {
        derivedKey[index] ^= u[index];
      }
      if (iteration % 1024 == 0) {
        await Future<void>.delayed(Duration.zero);
      }
    }
    return base64Url.encode(derivedKey);
  }

  bool _constantTimeEquals(String first, String second) {
    final firstBytes = utf8.encode(first);
    final secondBytes = utf8.encode(second);
    var difference = firstBytes.length ^ secondBytes.length;
    final length = max(firstBytes.length, secondBytes.length);
    for (var index = 0; index < length; index++) {
      final firstByte = index < firstBytes.length ? firstBytes[index] : 0;
      final secondByte = index < secondBytes.length ? secondBytes[index] : 0;
      difference |= firstByte ^ secondByte;
    }
    return difference == 0;
  }

  Future<void> _addColumnIfMissing(
    Database database,
    String table,
    String column,
    String declaration,
  ) async {
    final columns = await database.rawQuery('PRAGMA table_info($table)');
    if (columns.any((item) => item['name'] == column)) return;
    await database.execute(
      'ALTER TABLE $table ADD COLUMN $column $declaration',
    );
  }

  Future<void> _createSessionsTable(Database database) async {
    await database.execute('''
      CREATE TABLE IF NOT EXISTS $tableSessions (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        user_id TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
  }

  Future<void> _createChatTables(Database database) async {
    await database.execute('''
      CREATE TABLE IF NOT EXISTS $tableConversations (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        participant_a_id TEXT NOT NULL,
        participant_b_id TEXT NOT NULL,
        ride_id INTEGER,
        created_at TEXT NOT NULL,
        last_message_at TEXT,
        last_message_body TEXT,
        CHECK (participant_a_id <> participant_b_id),
        FOREIGN KEY (participant_a_id) REFERENCES $tableUsers (id) ON DELETE CASCADE,
        FOREIGN KEY (participant_b_id) REFERENCES $tableUsers (id) ON DELETE CASCADE,
        FOREIGN KEY (ride_id) REFERENCES $tableRides (id) ON DELETE CASCADE
      )
    ''');
    await database.execute('''
      CREATE UNIQUE INDEX IF NOT EXISTS conversations_pair_ride_unique
      ON $tableConversations (
        participant_a_id,
        participant_b_id,
        IFNULL(ride_id, 0)
      )
    ''');
    await database.execute('''
      CREATE INDEX IF NOT EXISTS conversations_participant_a_idx
      ON $tableConversations (participant_a_id, last_message_at)
    ''');
    await database.execute('''
      CREATE INDEX IF NOT EXISTS conversations_participant_b_idx
      ON $tableConversations (participant_b_id, last_message_at)
    ''');
    await database.execute('''
      CREATE TABLE IF NOT EXISTS $tableMessages (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        conversation_id INTEGER NOT NULL,
        sender_id TEXT NOT NULL,
        body TEXT NOT NULL CHECK (LENGTH(TRIM(body)) > 0),
        created_at TEXT NOT NULL,
        is_read INTEGER NOT NULL DEFAULT 0 CHECK (is_read IN (0, 1)),
        FOREIGN KEY (conversation_id) REFERENCES $tableConversations (id) ON DELETE CASCADE,
        FOREIGN KEY (sender_id) REFERENCES $tableUsers (id) ON DELETE CASCADE
      )
    ''');
    await database.execute('''
      CREATE INDEX IF NOT EXISTS messages_conversation_created_idx
      ON $tableMessages (conversation_id, created_at, id)
    ''');
    await database.execute('''
      CREATE INDEX IF NOT EXISTS messages_unread_idx
      ON $tableMessages (conversation_id, sender_id, is_read)
    ''');
  }

  Future<void> _createRideSearchStateTable(Database database) async {
    await database.execute('''
      CREATE TABLE IF NOT EXISTS $tableRideSearchState (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        pickup_address TEXT,
        pickup_latitude REAL,
        pickup_longitude REAL,
        dropoff_address TEXT,
        dropoff_latitude REAL,
        dropoff_longitude REAL
      )
    ''');
  }

  Future<RideSearchLocations> getRideSearchLocations() async {
    final database = await this.database;
    final rows = await database.query(
      tableRideSearchState,
      where: 'id = 1',
      limit: 1,
    );
    return rows.isEmpty
        ? const RideSearchLocations()
        : RideSearchLocations.fromMap(rows.first);
  }

  Future<void> saveRideSearchLocations(RideSearchLocations locations) async {
    final database = await this.database;
    await database.insert(
      tableRideSearchState,
      locations.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<LocalUser?> authenticate({
    required String email,
    required String password,
  }) async {
    final database = await this.database;
    final rows = await database.query(
      tableUsers,
      where: 'LOWER(email) = LOWER(?)',
      whereArgs: [email.trim().toLowerCase()],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final row = rows.first;
    final storedHash = row['password_hash'] as String?;
    final storedSalt = row['password_salt'] as String?;
    final scheme = row['password_scheme'] as String? ?? 'sha256-v1';
    final valid = storedHash != null && storedSalt != null
        ? _constantTimeEquals(
            storedHash,
            scheme == 'pbkdf2-sha256-v1'
                ? await _hashPassword(password, storedSalt)
                : _legacyHashPassword(password, storedSalt),
          )
        : _constantTimeEquals(password, row['password'] as String? ?? '');
    if (!valid) return null;
    if (scheme != 'pbkdf2-sha256-v1') {
      final salt = storedSalt ?? _newSalt();
      await database.update(
        tableUsers,
        {
          'password': '',
          'password_hash': await _hashPassword(password, salt),
          'password_salt': salt,
          'password_scheme': 'pbkdf2-sha256-v1',
        },
        where: 'id = ?',
        whereArgs: [row['id']],
      );
    }
    return LocalUser.fromMap(row);
  }

  Future<LocalUser> createUser({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    _validateRegistration(name: name, email: email, password: password);
    final database = await this.database;
    final normalizedEmail = email.trim().toLowerCase();
    final salt = _newSalt();
    final user = LocalUser(
      id: 'user-${DateTime.now().microsecondsSinceEpoch}',
      name: name.trim(),
      email: normalizedEmail,
      phone: phone.trim(),
    );
    final passwordHash = await _hashPassword(password, salt);
    await database.transaction((transaction) async {
      final existing = await transaction.query(
        tableUsers,
        columns: ['id'],
        where: 'LOWER(email) = LOWER(?)',
        whereArgs: [normalizedEmail],
        limit: 1,
      );
      if (existing.isNotEmpty) {
        throw StateError('An account with this email already exists.');
      }
      await transaction.insert(tableUsers, {
        ...user.toMap(),
        'password': '',
        'password_hash': passwordHash,
        'password_salt': salt,
        'password_scheme': 'pbkdf2-sha256-v1',
      });
    });
    return user;
  }

  void _validateRegistration({
    required String name,
    required String email,
    required String password,
  }) {
    if (name.trim().isEmpty) {
      throw ArgumentError('Name is required.');
    }
    if (!_isValidEmail(email)) {
      throw ArgumentError('Enter a valid email address.');
    }
    if (password.length < 8) {
      throw ArgumentError('Password must be at least 8 characters.');
    }
  }

  bool _isValidEmail(String email) => RegExp(
    r"^[A-Z0-9.!#$%&'*+/=?^_`{|}~-]+@[A-Z0-9](?:[A-Z0-9-]{0,61}[A-Z0-9])?(?:\.[A-Z0-9](?:[A-Z0-9-]{0,61}[A-Z0-9])?)+$",
    caseSensitive: false,
  ).hasMatch(email.trim());

  Future<LocalUser?> restoreSession() async {
    final database = await this.database;
    final sessions = await database.query(tableSessions, limit: 1);
    if (sessions.isEmpty) return null;
    final users = await database.query(
      tableUsers,
      where: 'id = ?',
      whereArgs: [sessions.first['user_id']],
      limit: 1,
    );
    return users.isEmpty ? null : LocalUser.fromMap(users.first);
  }

  Future<void> saveSession(String userId) async {
    final database = await this.database;
    await database.insert(tableSessions, {
      'id': 1,
      'user_id': userId,
      'updated_at': DateTime.now().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> clearSession() async {
    final database = await this.database;
    await database.delete(tableSessions);
  }

  Future<void> _createLocalSettingsTables(Database database) async {
    await database.execute('''
      CREATE TABLE IF NOT EXISTS $tableVehicles (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id TEXT NOT NULL UNIQUE,
        type TEXT NOT NULL,
        model TEXT NOT NULL,
        color TEXT NOT NULL,
        registration TEXT NOT NULL
      )
    ''');
    await database.execute('''
      CREATE TABLE IF NOT EXISTS $tablePayments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id TEXT NOT NULL UNIQUE,
        method TEXT NOT NULL
      )
    ''');
    await database.execute('''
      CREATE TABLE IF NOT EXISTS $tableNotificationPreferences (
        user_id TEXT PRIMARY KEY,
        booking_confirmations INTEGER NOT NULL DEFAULT 1,
        booking_cancellations INTEGER NOT NULL DEFAULT 1,
        ride_reminders INTEGER NOT NULL DEFAULT 1,
        general_notifications INTEGER NOT NULL DEFAULT 1
      )
    ''');
  }

  Future<void> _createSupportRequestsTable(Database database) async {
    await database.execute('''
      CREATE TABLE IF NOT EXISTS $tableSupportRequests (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id TEXT NOT NULL,
        subject TEXT NOT NULL,
        message TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');
  }

  Future<void> _createRidesTable(Database database) async {
    await database.execute('''
      CREATE TABLE $tableRides (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        userId TEXT NOT NULL DEFAULT 'demo-driver',
        driverName TEXT NOT NULL,
        rating REAL NOT NULL,
        vehicle TEXT NOT NULL,
        fromLocation TEXT NOT NULL,
        toLocation TEXT NOT NULL,
        fromLatitude REAL,
        fromLongitude REAL,
        toLatitude REAL,
        toLongitude REAL,
        date TEXT NOT NULL,
        time TEXT NOT NULL,
        seatsAvailable INTEGER NOT NULL,
        price REAL NOT NULL
      )
    ''');
  }

  Future<void> _insertDemoRides(Database database) async {
    for (final ride in _demoRides) {
      await database.insert(tableRides, ride.toMap());
    }
  }

  static const _demoRides = [
    Ride(
      driverName: 'Aditya Sharma',
      rating: 4.8,
      vehicle: 'Honda City · White',
      fromLocation: 'MVP Colony',
      toLocation: 'Rushikonda Beach',
      date: 'Today',
      time: '9:30 AM',
      seatsAvailable: 3,
      price: 60,
    ),
    Ride(
      driverName: 'Priya Reddy',
      rating: 4.9,
      vehicle: 'Hyundai i20 · Grey',
      fromLocation: 'Gajuwaka',
      toLocation: 'Vizag Steel Plant',
      date: 'Today',
      time: '8:15 AM',
      seatsAvailable: 2,
      price: 45,
    ),
    Ride(
      driverName: 'Karthik Rao',
      rating: 4.6,
      vehicle: 'Maruti Swift · Red',
      fromLocation: 'Dwaraka Nagar',
      toLocation: 'Andhra University',
      date: 'Tomorrow',
      time: '7:45 AM',
      seatsAvailable: 1,
      price: 35,
    ),
    Ride(
      driverName: 'Sneha Iyer',
      rating: 5.0,
      vehicle: 'Tata Nexon · Blue',
      fromLocation: 'Madhurawada',
      toLocation: 'RTC Complex',
      date: 'Tomorrow',
      time: '10:00 AM',
      seatsAvailable: 4,
      price: 50,
    ),
  ];

  Future<int> insertRide(Ride ride) async {
    final database = await this.database;
    final userId = _requireAuthenticatedUserId();
    final values = ride.toMap()..['userId'] = userId;
    return database.insert(tableRides, values);
  }

  String _requireAuthenticatedUserId() {
    final userId = SessionController.instance.userId;
    if (userId == null) {
      throw StateError('You must be logged in to perform this action.');
    }
    return userId;
  }

  String _currentUserId() => _requireAuthenticatedUserId();

  Future<LocalUser> getCurrentUser() async {
    final database = await this.database;
    final userId = _currentUserId();
    final rows = await database.query(
      tableUsers,
      where: 'id = ?',
      whereArgs: [userId],
      limit: 1,
    );
    return LocalUser.fromMap(rows.single);
  }

  Future<void> updateCurrentUser(LocalUser user) async {
    final database = await this.database;
    final normalizedEmail = user.email.trim().toLowerCase();
    final currentUserId = _currentUserId();
    if (!_isValidEmail(normalizedEmail)) {
      throw ArgumentError('Enter a valid email address.');
    }
    if (user.name.trim().isEmpty) throw ArgumentError('Name is required.');
    await database.transaction((transaction) async {
      final existing = await transaction.query(
        tableUsers,
        columns: ['id'],
        where: 'LOWER(email) = ? AND id != ?',
        whereArgs: [normalizedEmail, currentUserId],
        limit: 1,
      );
      if (existing.isNotEmpty) {
        throw StateError('An account with this email already exists.');
      }
      await transaction.update(
        tableUsers,
        user.toMap()
          ..remove('id')
          ..['email'] = normalizedEmail,
        where: 'id = ?',
        whereArgs: [currentUserId],
      );
    });
  }

  Future<List<LocalUser>> getChatContacts() async {
    final database = await this.database;
    final currentUserId = _currentUserId();
    final rows = await database.query(
      tableUsers,
      where: 'id != ?',
      whereArgs: [currentUserId],
      orderBy: 'name COLLATE NOCASE',
    );
    return rows.map(LocalUser.fromMap).toList();
  }

  Future<LocalUser?> getUserById(String userId) async {
    final database = await this.database;
    final rows = await database.query(
      tableUsers,
      where: 'id = ?',
      whereArgs: [userId],
      limit: 1,
    );
    return rows.isEmpty ? null : LocalUser.fromMap(rows.first);
  }

  Future<ChatConversation> startConversation({
    required String contactId,
    int? rideId,
  }) async {
    final currentUserId = _currentUserId();
    if (contactId == currentUserId) {
      throw StateError('You cannot start a conversation with yourself.');
    }

    final participantA = currentUserId.compareTo(contactId) < 0
        ? currentUserId
        : contactId;
    final participantB = currentUserId.compareTo(contactId) < 0
        ? contactId
        : currentUserId;
    final database = await this.database;
    return database.transaction((transaction) async {
      final users = await transaction.query(
        tableUsers,
        columns: ['id'],
        where: 'id IN (?, ?)',
        whereArgs: [participantA, participantB],
      );
      if (users.length != 2) {
        throw StateError('The selected demo account is no longer available.');
      }
      if (rideId != null) {
        final rides = await transaction.query(
          tableRides,
          columns: ['id'],
          where: 'id = ?',
          whereArgs: [rideId],
          limit: 1,
        );
        if (rides.isEmpty) {
          throw StateError('This ride is no longer available.');
        }
      }

      final now = DateTime.now().toIso8601String();
      await transaction.insert(tableConversations, {
        'participant_a_id': participantA,
        'participant_b_id': participantB,
        'ride_id': rideId,
        'created_at': now,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);

      final rows = await transaction.rawQuery(
        '''
        SELECT id FROM $tableConversations
        WHERE participant_a_id = ? AND participant_b_id = ?
          AND IFNULL(ride_id, 0) = ?
        LIMIT 1
        ''',
        [participantA, participantB, rideId ?? 0],
      );
      if (rows.isEmpty) {
        throw StateError('Unable to create the conversation.');
      }
      return _getConversation(
        transaction,
        rows.first['id'] as int,
        currentUserId,
      );
    });
  }

  Future<List<ChatConversation>> getConversations() async {
    final database = await this.database;
    final currentUserId = _currentUserId();
    final rows = await database.rawQuery(
      '''
      SELECT
        c.id,
        CASE WHEN c.participant_a_id = ? THEN c.participant_b_id
             ELSE c.participant_a_id END AS contact_id,
        COALESCE(u.name, 'Unknown participant') AS contact_name,
        c.last_message_body AS last_message,
        c.last_message_at,
        c.ride_id,
        (
          SELECT COUNT(*) FROM $tableMessages m
          WHERE m.conversation_id = c.id
            AND m.sender_id != ?
            AND m.is_read = 0
        ) AS unread_count
      FROM $tableConversations c
      LEFT JOIN $tableUsers u
        ON u.id = CASE WHEN c.participant_a_id = ? THEN c.participant_b_id
                       ELSE c.participant_a_id END
      WHERE c.participant_a_id = ? OR c.participant_b_id = ?
      ORDER BY c.last_message_at DESC, c.created_at DESC
      ''',
      [
        currentUserId,
        currentUserId,
        currentUserId,
        currentUserId,
        currentUserId,
      ],
    );
    return rows.map(ChatConversation.fromMap).toList();
  }

  Future<ChatConversation> getConversation(int conversationId) async {
    final database = await this.database;
    return _getConversation(database, conversationId, _currentUserId());
  }

  Future<ChatConversation> _getConversation(
    DatabaseExecutor database,
    int conversationId,
    String currentUserId,
  ) async {
    final rows = await database.rawQuery(
      '''
      SELECT
        c.id,
        CASE WHEN c.participant_a_id = ? THEN c.participant_b_id
             ELSE c.participant_a_id END AS contact_id,
        COALESCE(u.name, 'Unknown participant') AS contact_name,
        c.last_message_body AS last_message,
        c.last_message_at,
        c.ride_id,
        (
          SELECT COUNT(*) FROM $tableMessages m
          WHERE m.conversation_id = c.id
            AND m.sender_id != ?
            AND m.is_read = 0
        ) AS unread_count
      FROM $tableConversations c
      LEFT JOIN $tableUsers u
        ON u.id = CASE WHEN c.participant_a_id = ? THEN c.participant_b_id
                       ELSE c.participant_a_id END
      WHERE c.id = ? AND (c.participant_a_id = ? OR c.participant_b_id = ?)
      LIMIT 1
      ''',
      [
        currentUserId,
        currentUserId,
        currentUserId,
        conversationId,
        currentUserId,
        currentUserId,
      ],
    );
    if (rows.isEmpty) {
      throw StateError('This conversation is unavailable for this account.');
    }
    return ChatConversation.fromMap(rows.first);
  }

  Future<List<ChatMessage>> getMessages(int conversationId) async {
    final database = await this.database;
    final currentUserId = _currentUserId();
    return database.transaction((transaction) async {
      await _getConversation(transaction, conversationId, currentUserId);
      await transaction.update(
        tableMessages,
        {'is_read': 1},
        where: 'conversation_id = ? AND sender_id != ? AND is_read = 0',
        whereArgs: [conversationId, currentUserId],
      );
      final rows = await transaction.rawQuery(
        '''
        SELECT m.*, COALESCE(u.name, 'Unknown participant') AS sender_name
        FROM $tableMessages m
        LEFT JOIN $tableUsers u ON u.id = m.sender_id
        WHERE m.conversation_id = ?
        ORDER BY m.created_at, m.id
        ''',
        [conversationId],
      );
      return rows.map(ChatMessage.fromMap).toList();
    });
  }

  Future<ChatMessage> sendMessage({
    required int conversationId,
    required String body,
  }) async {
    final messageBody = body.trim();
    if (messageBody.isEmpty) throw ArgumentError('Message cannot be empty.');
    if (messageBody.length > 4000) {
      throw ArgumentError('Message must be 4,000 characters or fewer.');
    }
    final currentUserId = _currentUserId();
    final database = await this.database;
    return database.transaction((transaction) async {
      await _getConversation(transaction, conversationId, currentUserId);
      final createdAt = DateTime.now().toIso8601String();
      final messageId = await transaction.insert(tableMessages, {
        'conversation_id': conversationId,
        'sender_id': currentUserId,
        'body': messageBody,
        'created_at': createdAt,
        'is_read': 0,
      });
      await transaction.update(
        tableConversations,
        {'last_message_at': createdAt, 'last_message_body': messageBody},
        where: 'id = ?',
        whereArgs: [conversationId],
      );
      final users = await transaction.query(
        tableUsers,
        columns: ['name'],
        where: 'id = ?',
        whereArgs: [currentUserId],
        limit: 1,
      );
      if (users.isEmpty) {
        throw StateError('The current demo account is no longer available.');
      }
      return ChatMessage(
        id: messageId,
        senderId: currentUserId,
        senderName: users.first['name'] as String,
        body: messageBody,
        createdAt: createdAt,
        isRead: false,
      );
    });
  }

  Future<List<Map<String, Object?>>> getSupportRequests() async {
    final database = await this.database;
    return database.query(
      tableSupportRequests,
      where: 'user_id = ?',
      whereArgs: [_currentUserId()],
      orderBy: 'id DESC',
    );
  }

  Future<void> createSupportRequest({
    required String subject,
    required String message,
  }) async {
    final database = await this.database;
    await database.insert(tableSupportRequests, {
      'user_id': _currentUserId(),
      'subject': subject.trim(),
      'message': message.trim(),
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<Map<String, Object?>?> getVehicle() async {
    final database = await this.database;
    final rows = await database.query(
      tableVehicles,
      where: 'user_id = ?',
      whereArgs: [_currentUserId()],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<void> saveVehicle(Map<String, Object?> vehicle) async {
    final database = await this.database;
    await database.insert(tableVehicles, {
      'user_id': _currentUserId(),
      ...vehicle,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteVehicle() async {
    final database = await this.database;
    await database.delete(
      tableVehicles,
      where: 'user_id = ?',
      whereArgs: [_currentUserId()],
    );
  }

  Future<String?> getPaymentMethod() async {
    final database = await this.database;
    final rows = await database.query(
      tablePayments,
      columns: ['method'],
      where: 'user_id = ?',
      whereArgs: [_currentUserId()],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first['method'] as String;
  }

  Future<void> savePaymentMethod(String method) async {
    final database = await this.database;
    await database.insert(tablePayments, {
      'user_id': _currentUserId(),
      'method': method,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<Map<String, bool>> getNotificationPreferences() async {
    final database = await this.database;
    final rows = await database.query(
      tableNotificationPreferences,
      where: 'user_id = ?',
      whereArgs: [_currentUserId()],
      limit: 1,
    );
    if (rows.isEmpty) {
      await database.insert(tableNotificationPreferences, {
        'user_id': _currentUserId(),
      });
      return {
        'confirmations': true,
        'cancellations': true,
        'reminders': true,
        'general': true,
      };
    }
    final row = rows.first;
    return {
      'confirmations': row['booking_confirmations'] == 1,
      'cancellations': row['booking_cancellations'] == 1,
      'reminders': row['ride_reminders'] == 1,
      'general': row['general_notifications'] == 1,
    };
  }

  Future<void> saveNotificationPreferences(
    Map<String, bool> preferences,
  ) async {
    final database = await this.database;
    await database.insert(tableNotificationPreferences, {
      'user_id': _currentUserId(),
      'booking_confirmations': preferences['confirmations'] == true ? 1 : 0,
      'booking_cancellations': preferences['cancellations'] == true ? 1 : 0,
      'ride_reminders': preferences['reminders'] == true ? 1 : 0,
      'general_notifications': preferences['general'] == true ? 1 : 0,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Ride>> getPostedRides() async {
    final database = await this.database;
    final userId = SessionController.instance.userId;
    if (userId == null) return [];
    final rows = await database.query(
      tableRides,
      where: 'userId = ?',
      whereArgs: [userId],
      orderBy: 'id DESC',
    );
    return rows.map(Ride.fromMap).toList();
  }

  Future<int> getPostedRideCount() async {
    final database = await this.database;
    final userId = SessionController.instance.userId;
    if (userId == null) return 0;
    final result = await database.rawQuery(
      'SELECT COUNT(*) AS count FROM $tableRides WHERE userId = ?',
      [userId],
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<List<Ride>> getAllRides() async {
    final database = await this.database;
    final rows = await database.query(tableRides, orderBy: 'id DESC');
    return rows.map(Ride.fromMap).toList();
  }

  Future<Set<String>> getLocationSuggestions() async {
    final database = await this.database;
    final rows = await database.rawQuery('''
      SELECT fromLocation AS location FROM $tableRides
      UNION
      SELECT toLocation AS location FROM $tableRides
      ORDER BY location COLLATE NOCASE
    ''');
    return rows.map((row) => row['location'] as String).toSet();
  }

  Future<List<Ride>> findRides({
    String? fromLocation,
    String? toLocation,
    double? fromLatitude,
    double? fromLongitude,
    double? toLatitude,
    double? toLongitude,
  }) async {
    final database = await this.database;
    final rows = await database.query(tableRides, orderBy: 'id DESC');
    return rows.map(Ride.fromMap).where((ride) {
      final matchesPickup = _matchesRideLocation(
        rideLocation: ride.fromLocation,
        rideLatitude: ride.fromLatitude,
        rideLongitude: ride.fromLongitude,
        searchAddress: fromLocation,
        searchLatitude: fromLatitude,
        searchLongitude: fromLongitude,
      );
      final matchesDropoff = _matchesRideLocation(
        rideLocation: ride.toLocation,
        rideLatitude: ride.toLatitude,
        rideLongitude: ride.toLongitude,
        searchAddress: toLocation,
        searchLatitude: toLatitude,
        searchLongitude: toLongitude,
      );
      return matchesPickup && matchesDropoff;
    }).toList();
  }

  bool _matchesRideLocation({
    required String rideLocation,
    required double? rideLatitude,
    required double? rideLongitude,
    required String? searchAddress,
    required double? searchLatitude,
    required double? searchLongitude,
  }) {
    if (searchAddress == null) return true;
    if (searchLatitude != null &&
        searchLongitude != null &&
        rideLatitude != null &&
        rideLongitude != null) {
      return _distanceInKilometers(
            searchLatitude,
            searchLongitude,
            rideLatitude,
            rideLongitude,
          ) <=
          20;
    }

    final normalizedRide = rideLocation.trim().toLowerCase();
    final addressParts = searchAddress
        .split(',')
        .map((part) => part.trim().toLowerCase())
        .where((part) => part.isNotEmpty)
        .toList();
    return normalizedRide == searchAddress.trim().toLowerCase() ||
        addressParts.any(
          (part) =>
              part == normalizedRide ||
              (part.length >= 5 &&
                  (part.contains(normalizedRide) ||
                      normalizedRide.contains(part))),
        );
  }

  double _distanceInKilometers(
    double firstLatitude,
    double firstLongitude,
    double secondLatitude,
    double secondLongitude,
  ) {
    final latitudeDelta = _radians(secondLatitude - firstLatitude);
    final longitudeDelta = _radians(secondLongitude - firstLongitude);
    final a =
        sin(latitudeDelta / 2) * sin(latitudeDelta / 2) +
        cos(_radians(firstLatitude)) *
            cos(_radians(secondLatitude)) *
            sin(longitudeDelta / 2) *
            sin(longitudeDelta / 2);
    return 6371 * 2 * atan2(sqrt(a), sqrt(1 - a));
  }

  double _radians(double degrees) => degrees * pi / 180;

  Future<Ride?> getRideById(int id) async {
    final database = await this.database;
    final rows = await database.query(
      tableRides,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Ride.fromMap(rows.first);
  }

  Future<int> updateRide(Ride ride) async {
    final id = ride.id;
    if (id == null) {
      throw ArgumentError('Cannot update a ride without an id.');
    }

    final database = await this.database;
    final userId = _requireAuthenticatedUserId();
    final values = ride.toMap()
      ..remove('id')
      ..['userId'] = userId;
    final updated = await database.update(
      tableRides,
      values,
      where: 'id = ? AND userId = ?',
      whereArgs: [id, userId],
    );
    if (updated == 0) {
      throw StateError('You can only edit rides that you own.');
    }
    return updated;
  }

  Future<int> deleteRide(int id) async {
    final database = await this.database;
    final userId = _requireAuthenticatedUserId();
    return database.transaction((transaction) async {
      final rides = await transaction.query(
        tableRides,
        columns: ['id'],
        where: 'id = ? AND userId = ?',
        whereArgs: [id, userId],
        limit: 1,
      );
      if (rides.isEmpty) {
        throw StateError('You can only delete rides that you own.');
      }
      final bookings = await transaction.query(
        tableBookings,
        columns: ['id'],
        where: 'ride_id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (bookings.isNotEmpty) {
        throw StateError('A ride with bookings cannot be deleted.');
      }
      return transaction.delete(tableRides, where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<Booking> createBooking({
    required int rideId,
    required int seatsBooked,
  }) async {
    if (seatsBooked <= 0) throw ArgumentError('Seats booked must be positive.');
    final userId = _requireAuthenticatedUserId();
    final database = await this.database;
    return database.transaction((transaction) async {
      final rows = await transaction.query(
        tableRides,
        where: 'id = ?',
        whereArgs: [rideId],
        limit: 1,
      );
      if (rows.isEmpty) throw StateError('This ride no longer exists.');
      final ride = Ride.fromMap(rows.first);
      if (seatsBooked > ride.seatsAvailable) {
        throw StateError('Only ${ride.seatsAvailable} seats are available.');
      }

      final updated = await transaction.update(
        tableRides,
        {'seatsAvailable': ride.seatsAvailable - seatsBooked},
        where: 'id = ? AND seatsAvailable >= ?',
        whereArgs: [rideId, seatsBooked],
      );
      if (updated != 1) throw StateError('Seats are no longer available.');

      final createdAt = DateTime.now().toIso8601String();
      final bookingId = await transaction.insert(tableBookings, {
        'ride_id': rideId,
        'user_id': userId,
        'seats_booked': seatsBooked,
        'total_price': ride.price * seatsBooked,
        'status': 'confirmed',
        'created_at': createdAt,
      });
      return Booking(
        id: bookingId,
        rideId: rideId,
        userId: userId,
        driverName: ride.driverName,
        vehicle: ride.vehicle,
        fromLocation: ride.fromLocation,
        toLocation: ride.toLocation,
        fromLatitude: ride.fromLatitude,
        fromLongitude: ride.fromLongitude,
        toLatitude: ride.toLatitude,
        toLongitude: ride.toLongitude,
        date: ride.date,
        time: ride.time,
        pricePerSeat: ride.price,
        seatsBooked: seatsBooked,
        totalPrice: ride.price * seatsBooked,
        status: 'confirmed',
        createdAt: createdAt,
      );
    });
  }

  Future<List<Booking>> getBookingsForCurrentUser() async {
    final database = await this.database;
    final userId = SessionController.instance.userId;
    if (userId == null) return [];
    final rows = await database.rawQuery(
      '''
      SELECT
        b.id AS bookingId, b.ride_id AS rideId, b.seats_booked AS seatsBooked,
        b.user_id AS userId, b.total_price AS totalPrice, b.status, b.created_at AS createdAt,
        r.driverName, r.vehicle, r.fromLocation, r.toLocation, r.date, r.time,
        r.fromLatitude, r.fromLongitude, r.toLatitude, r.toLongitude,
        r.price AS pricePerSeat
      FROM $tableBookings b
      LEFT JOIN $tableRides r ON r.id = b.ride_id
      WHERE b.user_id = ?
      ORDER BY b.id DESC
    ''',
      [userId],
    );
    return rows.map(Booking.fromMap).toList();
  }

  Future<List<Booking>> getAllBookings() async {
    final database = await this.database;
    final rows = await database.rawQuery('''
      SELECT
        b.id AS bookingId,
        b.ride_id AS rideId,
        b.user_id AS userId,
        b.seats_booked AS seatsBooked,
        b.total_price AS totalPrice,
        b.status,
        b.created_at AS createdAt,
        r.driverName,
        r.vehicle,
        r.fromLocation,
        r.toLocation,
        r.fromLatitude,
        r.fromLongitude,
        r.toLatitude,
        r.toLongitude,
        r.date,
        r.time,
        r.price AS pricePerSeat
      FROM $tableBookings b
      LEFT JOIN $tableRides r ON r.id = b.ride_id
      ORDER BY b.id DESC
    ''');
    return rows.map(Booking.fromMap).toList();
  }

  Future<Booking?> getBookingById(int id) async {
    final bookings = await getAllBookings();
    for (final booking in bookings) {
      if (booking.id == id) return booking;
    }
    return null;
  }

  Future<Booking> cancelBooking(int bookingId) async {
    final database = await this.database;
    final userId = _requireAuthenticatedUserId();
    return database.transaction((transaction) async {
      final rows = await transaction.rawQuery(
        '''
        SELECT
          b.id AS bookingId,
          b.ride_id AS rideId,
          b.user_id AS userId,
          b.seats_booked AS seatsBooked,
          b.total_price AS totalPrice,
          b.status,
          b.created_at AS createdAt,
          r.driverName,
          r.vehicle,
          r.fromLocation,
          r.toLocation,
          r.fromLatitude,
          r.fromLongitude,
          r.toLatitude,
          r.toLongitude,
          r.date,
          r.time,
          r.price AS pricePerSeat
        FROM $tableBookings b
        LEFT JOIN $tableRides r ON r.id = b.ride_id
        WHERE b.id = ?
        LIMIT 1
      ''',
        [bookingId],
      );
      if (rows.isEmpty) throw StateError('This booking no longer exists.');
      final booking = Booking.fromMap(rows.first);
      if (booking.userId != userId) {
        throw StateError('You can only cancel your own booking.');
      }
      if (booking.isCancelled) {
        throw StateError('This booking is already cancelled.');
      }

      final rideRows = await transaction.query(
        tableRides,
        columns: ['id'],
        where: 'id = ?',
        whereArgs: [booking.rideId],
        limit: 1,
      );
      if (rideRows.isEmpty) {
        throw StateError('The booked ride no longer exists.');
      }
      final updatedBooking = await transaction.update(
        tableBookings,
        {'status': 'cancelled'},
        where: 'id = ? AND user_id = ? AND status != ?',
        whereArgs: [bookingId, userId, 'cancelled'],
      );
      if (updatedBooking != 1) {
        throw StateError('This booking could not be cancelled.');
      }
      final restoredSeats = await transaction.rawUpdate(
        'UPDATE $tableRides SET seatsAvailable = seatsAvailable + ? WHERE id = ?',
        [booking.seatsBooked, booking.rideId],
      );
      if (restoredSeats != 1) {
        throw StateError('The booked ride no longer exists.');
      }
      return Booking(
        id: booking.id,
        rideId: booking.rideId,
        userId: booking.userId,
        driverName: booking.driverName,
        vehicle: booking.vehicle,
        fromLocation: booking.fromLocation,
        toLocation: booking.toLocation,
        fromLatitude: booking.fromLatitude,
        fromLongitude: booking.fromLongitude,
        toLatitude: booking.toLatitude,
        toLongitude: booking.toLongitude,
        date: booking.date,
        time: booking.time,
        pricePerSeat: booking.pricePerSeat,
        seatsBooked: booking.seatsBooked,
        totalPrice: booking.totalPrice,
        status: 'cancelled',
        createdAt: booking.createdAt,
      );
    });
  }
}
