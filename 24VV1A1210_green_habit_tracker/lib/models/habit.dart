/// Habit model representing an eco habit tracked in SQLite.
class Habit {
  final String id;
  final String userId;
  final String name;
  final String description;
  final String category; // nature, recycling, water, energy, transport, shopping, lifestyle
  final String icon; // Material icon identifier
  final String frequency; // Daily, Weekdays, Weekends, Custom
  final List<int> customDays; // 0=Mon, 1=Tue, ..., 6=Sun
  final int? reminderHour;
  final int? reminderMinute;
  final DateTime createdDate;
  final DateTime? startDate;
  final List<String> completionDates; // 'YYYY-MM-DD'
  final int currentStreak;
  final int longestStreak;
  final bool paused;
  final double environmentalImpactValue; // kg CO2 saved per completion

  Habit({
    required this.id,
    this.userId = '',
    required this.name,
    this.description = '',
    this.category = 'lifestyle',
    this.icon = 'eco_outlined',
    this.frequency = 'Daily',
    this.customDays = const [],
    this.reminderHour,
    this.reminderMinute,
    required this.createdDate,
    this.startDate,
    this.completionDates = const [],
    this.currentStreak = 0,
    this.longestStreak = 0,
    this.paused = false,
    this.environmentalImpactValue = 1.0,
  });

  bool isCompletedOn(DateTime date) {
    final dateStr = _formatDate(date);
    return completionDates.contains(dateStr);
  }

  bool isCompletedToday() {
    return isCompletedOn(DateTime.now());
  }

  int get completionCount => completionDates.length;

  double get totalCO2Saved => completionCount * environmentalImpactValue;

  double getCompletionRate() {
    final daysSinceCreation = DateTime.now().difference(createdDate).inDays + 1;
    if (daysSinceCreation <= 0) return 0.0;
    return (completionCount / daysSinceCreation).clamp(0.0, 1.0);
  }

  Habit copyWith({
    String? id,
    String? userId,
    String? name,
    String? description,
    String? category,
    String? icon,
    String? frequency,
    List<int>? customDays,
    int? reminderHour,
    int? reminderMinute,
    DateTime? createdDate,
    DateTime? startDate,
    List<String>? completionDates,
    int? currentStreak,
    int? longestStreak,
    bool? paused,
    double? environmentalImpactValue,
  }) {
    return Habit(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      description: description ?? this.description,
      category: category ?? this.category,
      icon: icon ?? this.icon,
      frequency: frequency ?? this.frequency,
      customDays: customDays ?? this.customDays,
      reminderHour: reminderHour ?? this.reminderHour,
      reminderMinute: reminderMinute ?? this.reminderMinute,
      createdDate: createdDate ?? this.createdDate,
      startDate: startDate ?? this.startDate,
      completionDates: completionDates ?? this.completionDates,
      currentStreak: currentStreak ?? this.currentStreak,
      longestStreak: longestStreak ?? this.longestStreak,
      paused: paused ?? this.paused,
      environmentalImpactValue: environmentalImpactValue ?? this.environmentalImpactValue,
    );
  }

  /// SQLite mapping: to database map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'name': name,
      'description': description,
      'category': category.toLowerCase(),
      'icon': icon,
      'frequency': frequency,
      'custom_days': customDays.join(','),
      'reminder_hour': reminderHour,
      'reminder_minute': reminderMinute,
      'created_date': createdDate.toIso8601String(),
      'start_date': startDate?.toIso8601String(),
      'current_streak': currentStreak,
      'longest_streak': longestStreak,
      'paused': paused ? 1 : 0,
      'environmental_impact_value': environmentalImpactValue,
      'created_at': createdDate.toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
    };
  }

  /// SQLite mapping: from database row
  factory Habit.fromMap(Map<String, dynamic> map, {List<String> completions = const []}) {
    final customDaysStr = (map['custom_days'] as String?) ?? '';
    final List<int> days = customDaysStr.isEmpty
        ? []
        : customDaysStr.split(',').map((e) => int.tryParse(e.trim()) ?? 0).toList();

    return Habit(
      id: map['id'] as String,
      userId: (map['user_id'] as String?) ?? '',
      name: map['name'] as String,
      description: (map['description'] as String?) ?? '',
      category: (map['category'] as String?) ?? 'lifestyle',
      icon: (map['icon'] as String?) ?? 'eco_outlined',
      frequency: (map['frequency'] as String?) ?? 'Daily',
      customDays: days,
      reminderHour: map['reminder_hour'] as int?,
      reminderMinute: map['reminder_minute'] as int?,
      createdDate: DateTime.tryParse((map['created_date'] as String?) ?? '') ?? DateTime.now(),
      startDate: map['start_date'] != null ? DateTime.tryParse(map['start_date'] as String) : null,
      completionDates: completions,
      currentStreak: (map['current_streak'] as int?) ?? 0,
      longestStreak: (map['longest_streak'] as int?) ?? 0,
      paused: (map['paused'] as int? ?? 0) == 1,
      environmentalImpactValue: (map['environmental_impact_value'] as num?)?.toDouble() ?? 1.0,
    );
  }

  /// JSON serialization for backwards compatibility
  factory Habit.fromJson(Map<String, dynamic> json) {
    return Habit(
      id: json['id'] as String,
      userId: json['userId'] as String? ?? '',
      name: json['name'] as String,
      description: json['description'] as String? ?? '',
      category: json['category'] as String? ?? 'lifestyle',
      icon: json['icon'] as String? ?? 'eco_outlined',
      frequency: json['frequency'] as String? ?? 'Daily',
      customDays: List<int>.from((json['customDays'] as List?) ?? []),
      reminderHour: json['reminderHour'] as int?,
      reminderMinute: json['reminderMinute'] as int?,
      createdDate: DateTime.tryParse(json['createdDate'] as String? ?? '') ?? DateTime.now(),
      startDate: json['startDate'] != null ? DateTime.tryParse(json['startDate'] as String) : null,
      completionDates: List<String>.from((json['completionDates'] as List?) ?? []),
      currentStreak: json['currentStreak'] as int? ?? 0,
      longestStreak: json['longestStreak'] as int? ?? 0,
      paused: json['paused'] as bool? ?? false,
      environmentalImpactValue: (json['environmentalImpactValue'] as num?)?.toDouble() ?? 1.0,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'userId': userId,
    'name': name,
    'description': description,
    'category': category,
    'icon': icon,
    'frequency': frequency,
    'customDays': customDays,
    'reminderHour': reminderHour,
    'reminderMinute': reminderMinute,
    'createdDate': createdDate.toIso8601String(),
    'startDate': startDate?.toIso8601String(),
    'completionDates': completionDates,
    'currentStreak': currentStreak,
    'longestStreak': longestStreak,
    'paused': paused,
    'environmentalImpactValue': environmentalImpactValue,
  };

  static String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }
}
