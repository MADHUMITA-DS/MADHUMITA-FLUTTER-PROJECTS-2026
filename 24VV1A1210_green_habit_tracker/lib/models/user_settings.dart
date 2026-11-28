/// User preferences & settings model mapped to SQLite user_settings table.
class AppSettings {
  final int? id;
  final String userId;
  final bool darkModeEnabled;
  final bool notificationsEnabled;
  final int dailyGoal;
  final bool soundEnabled;
  final bool vibrationEnabled;

  AppSettings({
    this.id,
    this.userId = '',
    this.darkModeEnabled = false,
    this.notificationsEnabled = true,
    this.dailyGoal = 6,
    this.soundEnabled = true,
    this.vibrationEnabled = true,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'user_id': userId,
      'dark_mode_enabled': darkModeEnabled ? 1 : 0,
      'notifications_enabled': notificationsEnabled ? 1 : 0,
      'daily_goal': dailyGoal,
      'sound_enabled': soundEnabled ? 1 : 0,
      'vibration_enabled': vibrationEnabled ? 1 : 0,
      'updated_at': DateTime.now().toIso8601String(),
    };
  }

  factory AppSettings.fromMap(Map<String, dynamic> map) {
    return AppSettings(
      id: map['id'] as int?,
      userId: (map['user_id'] as String?) ?? '',
      darkModeEnabled: (map['dark_mode_enabled'] as int? ?? 0) == 1,
      notificationsEnabled: (map['notifications_enabled'] as int? ?? 1) == 1,
      dailyGoal: (map['daily_goal'] as int?) ?? 6,
      soundEnabled: (map['sound_enabled'] as int? ?? 1) == 1,
      vibrationEnabled: (map['vibration_enabled'] as int? ?? 1) == 1,
    );
  }

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      darkModeEnabled: json['darkModeEnabled'] as bool? ?? false,
      notificationsEnabled: json['notificationsEnabled'] as bool? ?? true,
      dailyGoal: json['dailyGoal'] as int? ?? 6,
      soundEnabled: json['soundEnabled'] as bool? ?? true,
      vibrationEnabled: json['vibrationEnabled'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
    'darkModeEnabled': darkModeEnabled,
    'notificationsEnabled': notificationsEnabled,
    'dailyGoal': dailyGoal,
    'soundEnabled': soundEnabled,
    'vibrationEnabled': vibrationEnabled,
  };

  AppSettings copyWith({
    int? id,
    String? userId,
    bool? darkModeEnabled,
    bool? notificationsEnabled,
    int? dailyGoal,
    bool? soundEnabled,
    bool? vibrationEnabled,
  }) {
    return AppSettings(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      darkModeEnabled: darkModeEnabled ?? this.darkModeEnabled,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      dailyGoal: dailyGoal ?? this.dailyGoal,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
    );
  }
}
