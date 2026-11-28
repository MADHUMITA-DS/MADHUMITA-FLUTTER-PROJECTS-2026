/// Habit completion entry recorded in SQLite habit_completions table.
class HabitCompletion {
  final int? id;
  final String habitId;
  final String userId;
  final String completionDate; // 'YYYY-MM-DD'
  final DateTime createdAt;

  HabitCompletion({
    this.id,
    required this.habitId,
    required this.userId,
    required this.completionDate,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'habit_id': habitId,
      'user_id': userId,
      'completion_date': completionDate,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory HabitCompletion.fromMap(Map<String, dynamic> map) {
    return HabitCompletion(
      id: map['id'] as int?,
      habitId: map['habit_id'] as String,
      userId: map['user_id'] as String,
      completionDate: map['completion_date'] as String,
      createdAt: DateTime.tryParse((map['created_at'] as String?) ?? '') ?? DateTime.now(),
    );
  }
}
