/// Database constants, table names, column names, and initial schema scripts
/// for Green Habit Tracker SQLite database.
class DatabaseConstants {
  static const String databaseName = 'green_habit_tracker.db';
  static const int databaseVersion = 1;

  // Table Names
  static const String tableUsers = 'users';
  static const String tableUserSettings = 'user_settings';
  static const String tableHabits = 'habits';
  static const String tableHabitCompletions = 'habit_completions';
  static const String tableUserAchievements = 'user_achievements';
  static const String tableEcoSessions = 'eco_sessions';
  static const String tableDailyRecords = 'daily_records';
  static const String tableDailyQuests = 'daily_quests';
  static const String tableAppSession = 'app_session';

  // Schema DDL Scripts
  static const String createTableUsers = '''
    CREATE TABLE IF NOT EXISTS $tableUsers (
      id TEXT PRIMARY KEY,
      email TEXT NOT NULL UNIQUE,
      name TEXT NOT NULL,
      password_hash TEXT NOT NULL,
      avatar_emoji TEXT DEFAULT '🌱',
      xp INTEGER NOT NULL DEFAULT 0,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    );
  ''';

  static const String createTableUserSettings = '''
    CREATE TABLE IF NOT EXISTS $tableUserSettings (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      user_id TEXT NOT NULL UNIQUE,
      dark_mode_enabled INTEGER NOT NULL DEFAULT 0,
      notifications_enabled INTEGER NOT NULL DEFAULT 1,
      daily_goal INTEGER NOT NULL DEFAULT 6,
      sound_enabled INTEGER NOT NULL DEFAULT 1,
      vibration_enabled INTEGER NOT NULL DEFAULT 1,
      updated_at TEXT NOT NULL,
      FOREIGN KEY (user_id) REFERENCES $tableUsers (id) ON DELETE CASCADE
    );
  ''';

  static const String createTableHabits = '''
    CREATE TABLE IF NOT EXISTS $tableHabits (
      id TEXT PRIMARY KEY,
      user_id TEXT NOT NULL,
      name TEXT NOT NULL,
      description TEXT,
      category TEXT NOT NULL DEFAULT 'lifestyle',
      icon TEXT NOT NULL DEFAULT 'eco_outlined',
      frequency TEXT NOT NULL DEFAULT 'Daily',
      custom_days TEXT DEFAULT '',
      reminder_hour INTEGER,
      reminder_minute INTEGER,
      created_date TEXT NOT NULL,
      start_date TEXT,
      current_streak INTEGER NOT NULL DEFAULT 0,
      longest_streak INTEGER NOT NULL DEFAULT 0,
      paused INTEGER NOT NULL DEFAULT 0,
      environmental_impact_value REAL NOT NULL DEFAULT 1.0,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      FOREIGN KEY (user_id) REFERENCES $tableUsers (id) ON DELETE CASCADE
    );
  ''';

  static const String createTableHabitCompletions = '''
    CREATE TABLE IF NOT EXISTS $tableHabitCompletions (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      habit_id TEXT NOT NULL,
      user_id TEXT NOT NULL,
      completion_date TEXT NOT NULL,
      created_at TEXT NOT NULL,
      UNIQUE (habit_id, completion_date),
      FOREIGN KEY (habit_id) REFERENCES $tableHabits (id) ON DELETE CASCADE,
      FOREIGN KEY (user_id) REFERENCES $tableUsers (id) ON DELETE CASCADE
    );
  ''';

  static const String createTableUserAchievements = '''
    CREATE TABLE IF NOT EXISTS $tableUserAchievements (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      user_id TEXT NOT NULL,
      achievement_id TEXT NOT NULL,
      unlocked INTEGER NOT NULL DEFAULT 1,
      unlocked_date TEXT NOT NULL,
      UNIQUE (user_id, achievement_id),
      FOREIGN KEY (user_id) REFERENCES $tableUsers (id) ON DELETE CASCADE
    );
  ''';

  static const String createTableEcoSessions = '''
    CREATE TABLE IF NOT EXISTS $tableEcoSessions (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      user_id TEXT NOT NULL,
      activity_name TEXT NOT NULL,
      duration_seconds INTEGER NOT NULL,
      co2_saved REAL NOT NULL,
      resource_saved REAL NOT NULL,
      resource_unit TEXT NOT NULL,
      xp_earned INTEGER NOT NULL,
      created_at TEXT NOT NULL,
      FOREIGN KEY (user_id) REFERENCES $tableUsers (id) ON DELETE CASCADE
    );
  ''';

  static const String createTableDailyRecords = '''
    CREATE TABLE IF NOT EXISTS $tableDailyRecords (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      user_id TEXT NOT NULL,
      record_date TEXT NOT NULL,
      score REAL NOT NULL DEFAULT 1.0,
      co2_saved REAL NOT NULL DEFAULT 0.0,
      created_at TEXT NOT NULL,
      UNIQUE (user_id, record_date),
      FOREIGN KEY (user_id) REFERENCES $tableUsers (id) ON DELETE CASCADE
    );
  ''';

  static const String createTableDailyQuests = '''
    CREATE TABLE IF NOT EXISTS $tableDailyQuests (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      user_id TEXT NOT NULL,
      quest_date TEXT NOT NULL,
      completed INTEGER NOT NULL DEFAULT 0,
      created_at TEXT NOT NULL,
      UNIQUE (user_id, quest_date),
      FOREIGN KEY (user_id) REFERENCES $tableUsers (id) ON DELETE CASCADE
    );
  ''';

  static const String createTableAppSession = '''
    CREATE TABLE IF NOT EXISTS $tableAppSession (
      key TEXT PRIMARY KEY,
      value TEXT NOT NULL
    );
  ''';

  // Indexes for high performance querying
  static const List<String> createIndexes = [
    'CREATE INDEX IF NOT EXISTS idx_habits_user ON $tableHabits (user_id);',
    'CREATE INDEX IF NOT EXISTS idx_completions_user_date ON $tableHabitCompletions (user_id, completion_date);',
    'CREATE INDEX IF NOT EXISTS idx_completions_habit ON $tableHabitCompletions (habit_id);',
    'CREATE INDEX IF NOT EXISTS idx_achievements_user ON $tableUserAchievements (user_id);',
    'CREATE INDEX IF NOT EXISTS idx_eco_sessions_user ON $tableEcoSessions (user_id);',
    'CREATE INDEX IF NOT EXISTS idx_daily_records_user ON $tableDailyRecords (user_id);',
  ];
}
