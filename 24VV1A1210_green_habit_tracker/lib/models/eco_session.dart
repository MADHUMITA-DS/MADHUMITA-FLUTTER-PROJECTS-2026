/// Logged live eco action session from stopwatch or activity timer
class EcoSession {
  final int? id;
  final String userId;
  final String activityName;
  final int durationSeconds;
  final double co2Saved;
  final double resourceSaved;
  final String resourceUnit;
  final int xpEarned;
  final DateTime createdAt;

  EcoSession({
    this.id,
    required this.userId,
    required this.activityName,
    required this.durationSeconds,
    required this.co2Saved,
    required this.resourceSaved,
    required this.resourceUnit,
    required this.xpEarned,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'user_id': userId,
      'activity_name': activityName,
      'duration_seconds': durationSeconds,
      'co2_saved': co2Saved,
      'resource_saved': resourceSaved,
      'resource_unit': resourceUnit,
      'xp_earned': xpEarned,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory EcoSession.fromMap(Map<String, dynamic> map) {
    return EcoSession(
      id: map['id'] as int?,
      userId: (map['user_id'] as String?) ?? '',
      activityName: (map['activity_name'] as String?) ?? '',
      durationSeconds: (map['duration_seconds'] as int?) ?? 0,
      co2Saved: (map['co2_saved'] as num?)?.toDouble() ?? 0.0,
      resourceSaved: (map['resource_saved'] as num?)?.toDouble() ?? 0.0,
      resourceUnit: (map['resource_unit'] as String?) ?? '',
      xpEarned: (map['xp_earned'] as int?) ?? 0,
      createdAt: DateTime.tryParse((map['created_at'] as String?) ?? '') ?? DateTime.now(),
    );
  }
}
