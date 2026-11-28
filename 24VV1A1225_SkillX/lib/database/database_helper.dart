import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  static final DatabaseHelper instance =
      DatabaseHelper._internal();

  static Database? _database;

  DatabaseHelper._internal();

  factory DatabaseHelper() {
    return instance;
  }

  // ============================================================
  // DATABASE INSTANCE
  // ============================================================

  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }

    _database = await _initDatabase();
    return _database!;
  }

  // ============================================================
  // DATABASE INITIALIZATION
  // ============================================================

  Future<Database> _initDatabase() async {
    final databasePath = await getDatabasesPath();

    final path = join(
      databasePath,
      'skillx.db',
    );

    return await openDatabase(
      path,

      // Version 6:
      // Adds role support for student/admin accounts.
      version: 6,

      onConfigure: (db) async {
        await db.execute(
          'PRAGMA foreign_keys = ON',
        );
      },

      onCreate: (db, version) async {
        await _createDatabase(db);
      },

      onUpgrade: (
        db,
        oldVersion,
        newVersion,
      ) async {
        // ======================================================
        // VERSION 2
        // ======================================================

        if (oldVersion < 2) {
          await _insertInitialSkills(db);
        }

        // ======================================================
        // VERSION 3 - REVIEWS
        // ======================================================

        if (oldVersion < 3) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS reviews (
              review_id INTEGER PRIMARY KEY AUTOINCREMENT,

              connection_id INTEGER NOT NULL,

              reviewer_id INTEGER NOT NULL,

              reviewed_user_id INTEGER NOT NULL,

              rating INTEGER NOT NULL
                CHECK(rating >= 1 AND rating <= 5),

              review_text TEXT,

              created_at TEXT NOT NULL,

              FOREIGN KEY (connection_id)
                REFERENCES connections(connection_id)
                ON DELETE CASCADE,

              FOREIGN KEY (reviewer_id)
                REFERENCES users(user_id)
                ON DELETE CASCADE,

              FOREIGN KEY (reviewed_user_id)
                REFERENCES users(user_id)
                ON DELETE CASCADE,

              UNIQUE(
                connection_id,
                reviewer_id
              )
            )
          ''');
        }

        // ======================================================
        // VERSION 4 - BLOCKS
        // ======================================================

        if (oldVersion < 4) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS blocks (
              block_id INTEGER PRIMARY KEY AUTOINCREMENT,

              blocker_id INTEGER NOT NULL,

              blocked_user_id INTEGER NOT NULL,

              created_at TEXT NOT NULL,

              FOREIGN KEY (blocker_id)
                REFERENCES users(user_id)
                ON DELETE CASCADE,

              FOREIGN KEY (blocked_user_id)
                REFERENCES users(user_id)
                ON DELETE CASCADE,

              UNIQUE(
                blocker_id,
                blocked_user_id
              )
            )
          ''');
        }

        // ======================================================
        // VERSION 5 - SETTINGS COLUMN FIX
        // ======================================================

        if (oldVersion < 5) {
          final columns = await db.rawQuery(
            'PRAGMA table_info(settings)',
          );

          final hasSettingsId = columns.any(
            (column) =>
                column['name']?.toString() ==
                'settings_id',
          );

          final hasSettingId = columns.any(
            (column) =>
                column['name']?.toString() ==
                'setting_id',
          );

          if (hasSettingsId && !hasSettingId) {
            await db.execute('''
              ALTER TABLE settings
              RENAME COLUMN settings_id TO setting_id
            ''');
          }
        }

        // ======================================================
        // VERSION 6 - USER ROLES
        // ======================================================
        //
        // Adds:
        //     role TEXT NOT NULL DEFAULT 'student'
        //
        // Existing users automatically become students.
        // Admin account will be created by DatabaseService.
        // ======================================================

        if (oldVersion < 6) {
          final columns = await db.rawQuery(
            'PRAGMA table_info(users)',
          );

          final hasRole = columns.any(
            (column) =>
                column['name']?.toString() == 'role',
          );

          if (!hasRole) {
            await db.execute('''
              ALTER TABLE users
              ADD COLUMN role TEXT NOT NULL
              DEFAULT 'student'
            ''');
          }
        }
      },
    );
  }

  // ============================================================
  // CREATE COMPLETE DATABASE
  // ============================================================

  Future<void> _createDatabase(
    Database db,
  ) async {
    // ============================================================
    // 1. USERS
    // ============================================================

    await db.execute('''
      CREATE TABLE users (
        user_id INTEGER PRIMARY KEY AUTOINCREMENT,

        full_name TEXT NOT NULL,

        email TEXT NOT NULL UNIQUE,

        password_hash TEXT NOT NULL,

        role TEXT NOT NULL
          DEFAULT 'student',

        account_status TEXT NOT NULL
          DEFAULT 'active',

        created_at TEXT NOT NULL,

        updated_at TEXT NOT NULL
      )
    ''');

    // ============================================================
    // 2. PROFILES
    // ============================================================

    await db.execute('''
      CREATE TABLE profiles (
        profile_id INTEGER PRIMARY KEY AUTOINCREMENT,

        user_id INTEGER NOT NULL UNIQUE,

        bio TEXT,

        college TEXT,

        department TEXT,

        year_of_study TEXT,

        profile_image TEXT,

        FOREIGN KEY (user_id)
          REFERENCES users(user_id)
          ON DELETE CASCADE
      )
    ''');

    // ============================================================
    // 3. SKILLS
    // ============================================================

    await db.execute('''
      CREATE TABLE skills (
        skill_id INTEGER PRIMARY KEY AUTOINCREMENT,

        skill_name TEXT NOT NULL UNIQUE,

        category TEXT NOT NULL,

        description TEXT
      )
    ''');

    // ============================================================
    // 4. USER SKILLS
    // ============================================================

    await db.execute('''
      CREATE TABLE user_skills (
        user_skill_id INTEGER PRIMARY KEY AUTOINCREMENT,

        user_id INTEGER NOT NULL,

        skill_id INTEGER NOT NULL,

        skill_type TEXT NOT NULL,

        FOREIGN KEY (user_id)
          REFERENCES users(user_id)
          ON DELETE CASCADE,

        FOREIGN KEY (skill_id)
          REFERENCES skills(skill_id)
          ON DELETE CASCADE,

        UNIQUE(
          user_id,
          skill_id,
          skill_type
        )
      )
    ''');

    // ============================================================
    // 5. EXCHANGE REQUESTS
    // ============================================================

    await db.execute('''
      CREATE TABLE exchange_requests (
        request_id INTEGER PRIMARY KEY AUTOINCREMENT,

        sender_id INTEGER NOT NULL,

        receiver_id INTEGER NOT NULL,

        skill_to_learn_id INTEGER NOT NULL,

        skill_to_teach_id INTEGER NOT NULL,

        message TEXT,

        status TEXT NOT NULL
          DEFAULT 'pending',

        created_at TEXT NOT NULL,

        updated_at TEXT NOT NULL,

        FOREIGN KEY (sender_id)
          REFERENCES users(user_id)
          ON DELETE CASCADE,

        FOREIGN KEY (receiver_id)
          REFERENCES users(user_id)
          ON DELETE CASCADE,

        FOREIGN KEY (skill_to_learn_id)
          REFERENCES skills(skill_id),

        FOREIGN KEY (skill_to_teach_id)
          REFERENCES skills(skill_id)
      )
    ''');

    // ============================================================
    // 6. CONNECTIONS
    // ============================================================

    await db.execute('''
      CREATE TABLE connections (
        connection_id INTEGER PRIMARY KEY AUTOINCREMENT,

        request_id INTEGER NOT NULL UNIQUE,

        user1_id INTEGER NOT NULL,

        user2_id INTEGER NOT NULL,

        status TEXT NOT NULL
          DEFAULT 'active',

        started_at TEXT NOT NULL,

        completed_at TEXT,

        FOREIGN KEY (request_id)
          REFERENCES exchange_requests(request_id)
          ON DELETE CASCADE,

        FOREIGN KEY (user1_id)
          REFERENCES users(user_id)
          ON DELETE CASCADE,

        FOREIGN KEY (user2_id)
          REFERENCES users(user_id)
          ON DELETE CASCADE
      )
    ''');

    // ============================================================
    // 7. MESSAGES
    // ============================================================

    await db.execute('''
      CREATE TABLE messages (
        message_id INTEGER PRIMARY KEY AUTOINCREMENT,

        connection_id INTEGER NOT NULL,

        sender_id INTEGER NOT NULL,

        message_text TEXT NOT NULL,

        sent_at TEXT NOT NULL,

        is_read INTEGER NOT NULL
          DEFAULT 0,

        FOREIGN KEY (connection_id)
          REFERENCES connections(connection_id)
          ON DELETE CASCADE,

        FOREIGN KEY (sender_id)
          REFERENCES users(user_id)
          ON DELETE CASCADE
      )
    ''');

    // ============================================================
    // 8. NOTIFICATIONS
    // ============================================================

    await db.execute('''
      CREATE TABLE notifications (
        notification_id INTEGER PRIMARY KEY AUTOINCREMENT,

        user_id INTEGER NOT NULL,

        notification_type TEXT NOT NULL,

        title TEXT NOT NULL,

        message TEXT NOT NULL,

        reference_id INTEGER,

        is_read INTEGER NOT NULL
          DEFAULT 0,

        created_at TEXT NOT NULL,

        FOREIGN KEY (user_id)
          REFERENCES users(user_id)
          ON DELETE CASCADE
      )
    ''');

    // ============================================================
    // 9. REPORTS
    // ============================================================

    await db.execute('''
      CREATE TABLE reports (
        report_id INTEGER PRIMARY KEY AUTOINCREMENT,

        reporter_id INTEGER NOT NULL,

        reported_user_id INTEGER,

        reason TEXT NOT NULL,

        description TEXT,

        status TEXT NOT NULL
          DEFAULT 'pending',

        created_at TEXT NOT NULL,

        FOREIGN KEY (reporter_id)
          REFERENCES users(user_id)
          ON DELETE CASCADE,

        FOREIGN KEY (reported_user_id)
          REFERENCES users(user_id)
          ON DELETE SET NULL
      )
    ''');

    // ============================================================
    // 10. SETTINGS
    // ============================================================

    await db.execute('''
      CREATE TABLE settings (
        setting_id INTEGER PRIMARY KEY AUTOINCREMENT,

        user_id INTEGER NOT NULL UNIQUE,

        notifications_enabled INTEGER NOT NULL
          DEFAULT 1,

        dark_mode_enabled INTEGER NOT NULL
          DEFAULT 0,

        FOREIGN KEY (user_id)
          REFERENCES users(user_id)
          ON DELETE CASCADE
      )
    ''');

    // ============================================================
    // 11. REVIEWS
    // ============================================================

    await db.execute('''
      CREATE TABLE reviews (
        review_id INTEGER PRIMARY KEY AUTOINCREMENT,

        connection_id INTEGER NOT NULL,

        reviewer_id INTEGER NOT NULL,

        reviewed_user_id INTEGER NOT NULL,

        rating INTEGER NOT NULL
          CHECK(rating >= 1 AND rating <= 5),

        review_text TEXT,

        created_at TEXT NOT NULL,

        FOREIGN KEY (connection_id)
          REFERENCES connections(connection_id)
          ON DELETE CASCADE,

        FOREIGN KEY (reviewer_id)
          REFERENCES users(user_id)
          ON DELETE CASCADE,

        FOREIGN KEY (reviewed_user_id)
          REFERENCES users(user_id)
          ON DELETE CASCADE,

        UNIQUE(
          connection_id,
          reviewer_id
        )
      )
    ''');

    // ============================================================
    // 12. BLOCKS
    // ============================================================

    await db.execute('''
      CREATE TABLE blocks (
        block_id INTEGER PRIMARY KEY AUTOINCREMENT,

        blocker_id INTEGER NOT NULL,

        blocked_user_id INTEGER NOT NULL,

        created_at TEXT NOT NULL,

        FOREIGN KEY (blocker_id)
          REFERENCES users(user_id)
          ON DELETE CASCADE,

        FOREIGN KEY (blocked_user_id)
          REFERENCES users(user_id)
          ON DELETE CASCADE,

        UNIQUE(
          blocker_id,
          blocked_user_id
        )
      )
    ''');

    // ============================================================
    // INITIAL SKILLS
    // ============================================================

    await _insertInitialSkills(db);
  }

  // ============================================================
  // INITIAL SKILLS
  // ============================================================

  Future<void> _insertInitialSkills(
    Database db,
  ) async {
    final skills = [
      {
        'skill_name': 'Java',
        'category': 'Programming',
        'description':
            'Learn Java programming and object-oriented concepts.',
      },
      {
        'skill_name': 'Python',
        'category': 'Programming',
        'description':
            'Learn Python programming and application development.',
      },
      {
        'skill_name': 'Flutter',
        'category': 'Programming',
        'description':
            'Build cross-platform mobile applications using Flutter.',
      },
      {
        'skill_name': 'Dart',
        'category': 'Programming',
        'description':
            'Learn Dart programming for Flutter development.',
      },
      {
        'skill_name': 'C Programming',
        'category': 'Programming',
        'description':
            'Learn C programming fundamentals and problem solving.',
      },
      {
        'skill_name': 'C++',
        'category': 'Programming',
        'description':
            'Learn C++ programming and object-oriented concepts.',
      },
      {
        'skill_name': 'JavaScript',
        'category': 'Programming',
        'description':
            'Learn JavaScript for modern web development.',
      },
      {
        'skill_name': 'React',
        'category': 'Programming',
        'description':
            'Learn React for building modern user interfaces.',
      },
      {
        'skill_name': 'HTML & CSS',
        'category': 'Programming',
        'description':
            'Learn HTML and CSS for web development.',
      },
      {
        'skill_name': 'Node.js',
        'category': 'Programming',
        'description':
            'Learn server-side development using Node.js.',
      },
      {
        'skill_name': 'Web Development',
        'category': 'Programming',
        'description':
            'Learn modern web development technologies.',
      },
      {
        'skill_name': 'UI/UX Design',
        'category': 'Design',
        'description':
            'Learn user interface and user experience design.',
      },
      {
        'skill_name': 'Graphic Design',
        'category': 'Design',
        'description':
            'Learn graphic design and visual communication.',
      },
      {
        'skill_name': 'Video Editing',
        'category': 'Creative',
        'description':
            'Learn video editing and content creation.',
      },
      {
        'skill_name': 'Photography',
        'category': 'Creative',
        'description':
            'Learn photography techniques and visual storytelling.',
      },
      {
        'skill_name': 'Digital Marketing',
        'category': 'Business',
        'description':
            'Learn digital marketing strategies and techniques.',
      },
      {
        'skill_name': 'Public Speaking',
        'category': 'Creative',
        'description':
            'Develop confidence and public speaking skills.',
      },
      {
        'skill_name': 'English',
        'category': 'Languages',
        'description':
            'Improve English communication and language skills.',
      },
      {
        'skill_name': 'Communication',
        'category': 'Languages',
        'description':
            'Improve communication and interpersonal skills.',
      },
      {
        'skill_name': 'Data Science',
        'category': 'Programming',
        'description':
            'Learn data analysis, visualization and data science.',
      },
      {
        'skill_name': 'Machine Learning',
        'category': 'Programming',
        'description':
            'Learn machine learning concepts and applications.',
      },
    ];

    for (final skill in skills) {
      await db.insert(
        'skills',
        skill,
        conflictAlgorithm:
            ConflictAlgorithm.ignore,
      );
    }
  }

  // ============================================================
  // CLOSE DATABASE
  // ============================================================

  Future<void> closeDatabase() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }
}