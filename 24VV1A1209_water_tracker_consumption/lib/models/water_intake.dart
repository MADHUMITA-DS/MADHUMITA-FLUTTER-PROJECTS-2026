class WaterIntake {
  final int? id;
  final int userId;
  final int amountMl;
  final DateTime consumedAt;
  final DateTime createdAt;
  final String? note;

  const WaterIntake({
    this.id,
    required this.userId,
    required this.amountMl,
    required this.consumedAt,
    required this.createdAt,
    this.note,
  });

  factory WaterIntake.fromMap(Map<String, dynamic> map) {
    return WaterIntake(
      id: map['id'] as int?,
      userId: map['user_id'] as int? ?? 0,
      amountMl: map['amount_ml'] as int? ?? 0,
      consumedAt: DateTime.parse(map['consumed_at'] as String),
      createdAt: DateTime.parse(map['created_at'] as String),
      note: map['note'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'user_id': userId,
      'amount_ml': amountMl,
      'consumed_at': consumedAt.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      if (note != null) 'note': note,
    };
  }
}
