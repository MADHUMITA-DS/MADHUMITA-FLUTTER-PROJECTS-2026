class UserSettings {
  final int? id;
  final int userId;
  final int dailyGoalMl;
  final bool reminderEnabled;
  final String? reminderStartTime;
  final String? reminderEndTime;
  final int reminderIntervalMinutes;
  final String themeMode;
  final String measurementUnit;
  final bool soundEnabled;
  final bool vibrationEnabled;
  final DateTime createdAt;
  final DateTime updatedAt;

  const UserSettings({
    this.id,
    required this.userId,
    required this.dailyGoalMl,
    required this.reminderEnabled,
    this.reminderStartTime,
    this.reminderEndTime,
    required this.reminderIntervalMinutes,
    required this.themeMode,
    required this.measurementUnit,
    required this.soundEnabled,
    required this.vibrationEnabled,
    required this.createdAt,
    required this.updatedAt,
  });

  factory UserSettings.fromMap(Map<String, dynamic> map) {
    return UserSettings(
      id: map['id'] as int?,
      userId: map['user_id'] as int? ?? 0,
      dailyGoalMl: map['daily_goal_ml'] as int? ?? 2500,
      reminderEnabled: (map['reminder_enabled'] as int? ?? 0) == 1,
      reminderStartTime: map['reminder_start_time'] as String?,
      reminderEndTime: map['reminder_end_time'] as String?,
      reminderIntervalMinutes: map['reminder_interval_minutes'] as int? ?? 90,
      themeMode: map['theme_mode'] as String? ?? 'system',
      measurementUnit: map['measurement_unit'] as String? ?? 'ml',
      soundEnabled: (map['sound_enabled'] as int? ?? 1) == 1,
      vibrationEnabled: (map['vibration_enabled'] as int? ?? 1) == 1,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  UserSettings copyWith({
    int? id,
    int? userId,
    int? dailyGoalMl,
    bool? reminderEnabled,
    String? reminderStartTime,
    String? reminderEndTime,
    int? reminderIntervalMinutes,
    String? themeMode,
    String? measurementUnit,
    bool? soundEnabled,
    bool? vibrationEnabled,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserSettings(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      dailyGoalMl: dailyGoalMl ?? this.dailyGoalMl,
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
      reminderStartTime: reminderStartTime ?? this.reminderStartTime,
      reminderEndTime: reminderEndTime ?? this.reminderEndTime,
      reminderIntervalMinutes:
          reminderIntervalMinutes ?? this.reminderIntervalMinutes,
      themeMode: themeMode ?? this.themeMode,
      measurementUnit: measurementUnit ?? this.measurementUnit,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'user_id': userId,
      'daily_goal_ml': dailyGoalMl,
      'reminder_enabled': reminderEnabled ? 1 : 0,
      'reminder_start_time': reminderStartTime,
      'reminder_end_time': reminderEndTime,
      'reminder_interval_minutes': reminderIntervalMinutes,
      'theme_mode': themeMode,
      'measurement_unit': measurementUnit,
      'sound_enabled': soundEnabled ? 1 : 0,
      'vibration_enabled': vibrationEnabled ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}
