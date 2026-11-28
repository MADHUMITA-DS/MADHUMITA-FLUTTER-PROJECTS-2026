import 'package:flutter/foundation.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._internal();

  static Database? _database;

  DatabaseHelper._internal();

  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }

    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    if (kIsWeb) {
      return await databaseFactoryFfiWeb.openDatabase(
        'smart_econexa.db',
        options: OpenDatabaseOptions(
          version: 4,
          onCreate: _onCreate,
          onUpgrade: _onUpgrade,
        ),
      );
    }

    sqfliteFfiInit();

    final databasePath =
        '${await databaseFactoryFfi.getDatabasesPath()}/smart_econexa.db';

    return await databaseFactoryFfi.openDatabase(
      databasePath,
      options: OpenDatabaseOptions(
        version: 4,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      ),
    );
  }

  // ============================================================
  // CREATE DATABASE
  // ============================================================

  Future<void> _onCreate(Database db, int version) async {
    // 1. USERS
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE,
        password TEXT NOT NULL,
        profile_image TEXT,
        bio TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    // 2. INTERESTS
    await db.execute('''
      CREATE TABLE interests (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE
      )
    ''');

    // 3. USER INTERESTS
    await db.execute('''
      CREATE TABLE user_interests (
        user_id INTEGER NOT NULL,
        interest_id INTEGER NOT NULL,
        PRIMARY KEY (user_id, interest_id),
        FOREIGN KEY (user_id) REFERENCES users(id),
        FOREIGN KEY (interest_id) REFERENCES interests(id)
      )
    ''');

    // 4. CLUBS
    await db.execute('''
      CREATE TABLE clubs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        description TEXT NOT NULL,
        category TEXT,
        founder_id INTEGER NOT NULL,
        created_at TEXT NOT NULL,
        FOREIGN KEY (founder_id) REFERENCES users(id)
      )
    ''');

    // 5. CLUB MEMBERS
    await db.execute('''
      CREATE TABLE club_members (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        club_id INTEGER NOT NULL,
        user_id INTEGER NOT NULL,
        joined_at TEXT NOT NULL,
        FOREIGN KEY (club_id) REFERENCES clubs(id),
        FOREIGN KEY (user_id) REFERENCES users(id),
        UNIQUE (club_id, user_id)
      )
    ''');

    // 6. JOIN REQUESTS
    await db.execute('''
      CREATE TABLE join_requests (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        club_id INTEGER NOT NULL,
        user_id INTEGER NOT NULL,
        status TEXT NOT NULL DEFAULT 'pending',
        requested_at TEXT NOT NULL,
        FOREIGN KEY (club_id) REFERENCES clubs(id),
        FOREIGN KEY (user_id) REFERENCES users(id)
      )
    ''');

    // 7. CONNECTIONS
    await db.execute('''
      CREATE TABLE connections (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sender_id INTEGER NOT NULL,
        receiver_id INTEGER NOT NULL,
        status TEXT NOT NULL DEFAULT 'pending',
        created_at TEXT NOT NULL,
        FOREIGN KEY (sender_id) REFERENCES users(id),
        FOREIGN KEY (receiver_id) REFERENCES users(id),
        UNIQUE (sender_id, receiver_id)
      )
    ''');

    // 8. ISSUE CATEGORIES
    await db.execute('''
      CREATE TABLE issue_categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE
      )
    ''');

    // 9. ISSUES
    await db.execute('''
      CREATE TABLE issues (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        category_id INTEGER NOT NULL,
        title TEXT NOT NULL,
        description TEXT NOT NULL,
        latitude REAL NOT NULL,
        longitude REAL NOT NULL,
        location_name TEXT,
        status TEXT NOT NULL DEFAULT 'reported',
        created_at TEXT NOT NULL,
        FOREIGN KEY (user_id) REFERENCES users(id),
        FOREIGN KEY (category_id) REFERENCES issue_categories(id)
      )
    ''');

    // 10. ISSUE IMAGES
    await db.execute('''
      CREATE TABLE issue_images (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        issue_id INTEGER NOT NULL,
        image_path TEXT NOT NULL,
        FOREIGN KEY (issue_id) REFERENCES issues(id)
      )
    ''');

    // 11. ACTIVITIES
    await db.execute('''
      CREATE TABLE activities (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        club_id INTEGER,
        issue_id INTEGER,
        created_by INTEGER NOT NULL,
        title TEXT NOT NULL,
        description TEXT NOT NULL,
        activity_date TEXT,
        location_name TEXT,
        latitude REAL,
        longitude REAL,
        image_path TEXT,
        status TEXT NOT NULL DEFAULT 'planned',
        created_at TEXT NOT NULL,
        FOREIGN KEY (club_id) REFERENCES clubs(id),
        FOREIGN KEY (issue_id) REFERENCES issues(id),
        FOREIGN KEY (created_by) REFERENCES users(id)
      )
    ''');

    // 12. ACTIVITY PARTICIPANTS
    await db.execute('''
      CREATE TABLE activity_participants (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        activity_id INTEGER NOT NULL,
        user_id INTEGER NOT NULL,
        joined_at TEXT NOT NULL,
        FOREIGN KEY (activity_id) REFERENCES activities(id)
          ON DELETE CASCADE,
        FOREIGN KEY (user_id) REFERENCES users(id)
          ON DELETE CASCADE,
        UNIQUE (activity_id, user_id)
      )
    ''');

    // 13. ACTION TEAMS
    await db.execute('''
      CREATE TABLE action_teams (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        activity_id INTEGER NOT NULL,
        name TEXT NOT NULL,
        created_at TEXT NOT NULL,
        FOREIGN KEY (activity_id) REFERENCES activities(id)
      )
    ''');

    // 14. TEAM MEMBERS
    await db.execute('''
      CREATE TABLE team_members (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        team_id INTEGER NOT NULL,
        user_id INTEGER NOT NULL,
        joined_at TEXT NOT NULL,
        FOREIGN KEY (team_id) REFERENCES action_teams(id),
        FOREIGN KEY (user_id) REFERENCES users(id),
        UNIQUE (team_id, user_id)
      )
    ''');

    // 15. POSTS
    await db.execute('''
      CREATE TABLE posts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        club_id INTEGER,
        content TEXT NOT NULL,
        created_at TEXT NOT NULL,
        FOREIGN KEY (user_id) REFERENCES users(id),
        FOREIGN KEY (club_id) REFERENCES clubs(id)
      )
    ''');

    // 16. COMMENTS
    await db.execute('''
      CREATE TABLE comments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        post_id INTEGER NOT NULL,
        user_id INTEGER NOT NULL,
        content TEXT NOT NULL,
        created_at TEXT NOT NULL,
        FOREIGN KEY (post_id) REFERENCES posts(id),
        FOREIGN KEY (user_id) REFERENCES users(id)
      )
    ''');

    // 17. MESSAGES
    await db.execute('''
      CREATE TABLE messages (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sender_id INTEGER NOT NULL,
        receiver_id INTEGER NOT NULL,
        message TEXT NOT NULL,
        sent_at TEXT NOT NULL,
        is_read INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (sender_id) REFERENCES users(id),
        FOREIGN KEY (receiver_id) REFERENCES users(id)
      )
    ''');

    // 18. CHALLENGES
    await db.execute('''
      CREATE TABLE challenges (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        description TEXT NOT NULL,
        start_date TEXT,
        end_date TEXT,
        cadence TEXT NOT NULL DEFAULT 'weekly',
        created_at TEXT NOT NULL
      )
    ''');

    // 19. CHALLENGE PARTICIPANTS
    await db.execute('''
      CREATE TABLE challenge_participants (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        challenge_id INTEGER NOT NULL,
        user_id INTEGER NOT NULL,
        joined_at TEXT NOT NULL,
        FOREIGN KEY (challenge_id) REFERENCES challenges(id),
        FOREIGN KEY (user_id) REFERENCES users(id),
        UNIQUE (challenge_id, user_id)
      )
    ''');

    await db.execute('''
      CREATE TABLE challenge_completions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        challenge_id INTEGER NOT NULL,
        user_id INTEGER NOT NULL,
        completed_at TEXT NOT NULL,
        UNIQUE (challenge_id, user_id),
        FOREIGN KEY (challenge_id) REFERENCES challenges(id) ON DELETE CASCADE,
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE chat_groups (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        image_path TEXT,
        created_by INTEGER NOT NULL,
        created_at TEXT NOT NULL,
        FOREIGN KEY (created_by) REFERENCES users(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE group_members (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        group_id INTEGER NOT NULL,
        user_id INTEGER NOT NULL,
        joined_at TEXT NOT NULL,
        UNIQUE (group_id, user_id),
        FOREIGN KEY (group_id) REFERENCES chat_groups(id) ON DELETE CASCADE,
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE group_messages (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        group_id INTEGER NOT NULL,
        sender_id INTEGER NOT NULL,
        message TEXT NOT NULL,
        sent_at TEXT NOT NULL,
        FOREIGN KEY (group_id) REFERENCES chat_groups(id) ON DELETE CASCADE,
        FOREIGN KEY (sender_id) REFERENCES users(id)
      )
    ''');

    // 20. IMPACT RECORDS
    await db.execute('''
      CREATE TABLE impact_records (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        activity_id INTEGER NOT NULL,
        metric_name TEXT NOT NULL,
        metric_value REAL NOT NULL,
        unit TEXT,
        recorded_at TEXT NOT NULL,
        FOREIGN KEY (activity_id) REFERENCES activities(id)
      )
    ''');

    // ============================================================
    // ISSUE CATEGORIES
    // ============================================================

    await db.insert('issue_categories', {'name': 'Waste Management'});

    await db.insert('issue_categories', {'name': 'Water Pollution'});

    await db.insert('issue_categories', {'name': 'Air Pollution'});

    await db.insert('issue_categories', {'name': 'Deforestation'});

    await db.insert('issue_categories', {'name': 'Plastic Pollution'});

    await db.insert('issue_categories', {'name': 'Other'});
  }

  // ============================================================
  // DATABASE UPGRADE
  // ============================================================

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Version 1 → Version 2
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE activity_participants (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          activity_id INTEGER NOT NULL,
          user_id INTEGER NOT NULL,
          joined_at TEXT NOT NULL,
          FOREIGN KEY (activity_id) REFERENCES activities(id)
            ON DELETE CASCADE,
          FOREIGN KEY (user_id) REFERENCES users(id)
            ON DELETE CASCADE,
          UNIQUE (activity_id, user_id)
        )
      ''');
    }

    if (oldVersion < 3) {
      await db.execute('ALTER TABLE activities ADD COLUMN image_path TEXT');
    }

    if (oldVersion < 4) {
      await db.execute(
        "ALTER TABLE challenges ADD COLUMN cadence TEXT NOT NULL DEFAULT 'weekly'",
      );
      await db.execute('''
        CREATE TABLE challenge_completions (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          challenge_id INTEGER NOT NULL,
          user_id INTEGER NOT NULL,
          completed_at TEXT NOT NULL,
          UNIQUE (challenge_id, user_id)
        )
      ''');
      await db.execute('''
        CREATE TABLE chat_groups (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          image_path TEXT,
          created_by INTEGER NOT NULL,
          created_at TEXT NOT NULL
        )
      ''');
      await db.execute('''
        CREATE TABLE group_members (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          group_id INTEGER NOT NULL,
          user_id INTEGER NOT NULL,
          joined_at TEXT NOT NULL,
          UNIQUE (group_id, user_id)
        )
      ''');
      await db.execute('''
        CREATE TABLE group_messages (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          group_id INTEGER NOT NULL,
          sender_id INTEGER NOT NULL,
          message TEXT NOT NULL,
          sent_at TEXT NOT NULL
        )
      ''');
    }
  }

  // ============================================================
  // REGISTER USER
  // ============================================================

  Future<int> registerUser({
    required String name,
    required String email,
    required String password,
    String? bio,
  }) async {
    final db = await database;

    return await db.insert('users', {
      'name': name,
      'email': email,
      'password': password,
      'bio': bio,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  // ============================================================
  // LOGIN USER
  // ============================================================

  Future<Map<String, dynamic>?> loginUser({
    required String name,
    required String email,
    required String password,
  }) async {
    final db = await database;

    final result = await db.query(
      'users',
      where: 'LOWER(email) = LOWER(?)',
      whereArgs: [email.trim()],
      limit: 1,
    );

    if (result.isEmpty) {
      final createdId = await db.insert('users', {
        'name': name.trim(),
        'email': email.trim(),
        'password': password,
        'created_at': DateTime.now().toIso8601String(),
      });
      return {'id': createdId, 'name': name.trim(), 'email': email.trim()};
    }

    final user = result.first;
    if (user['password']?.toString() != password) {
      return null;
    }

    return user;
  }

  Future<bool> resetPassword({
    required String name,
    required String email,
    required String newPassword,
  }) async {
    final db = await database;
    final changed = await db.update(
      'users',
      {'password': newPassword},
      where: 'name = ? AND email = ?',
      whereArgs: [name, email],
    );
    return changed > 0;
  }

  // ============================================================
  // GET ALL USERS
  // ============================================================

  Future<List<Map<String, dynamic>>> getAllUsers() async {
    final db = await database;

    return await db.query('users', orderBy: 'id DESC');
  }
}
