class UserProfile {
  final int? id;
  final String name;
  final String email;
  final String passwordHash;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int? age;
  final String? gender;
  final double? weightKg;
  final String? activityLevel;
  final bool isActive;
  final bool onboardingCompleted;

  const UserProfile({
    this.id,
    required this.name,
    required this.email,
    required this.passwordHash,
    required this.createdAt,
    required this.updatedAt,
    this.age,
    this.gender,
    this.weightKg,
    this.activityLevel,
    this.isActive = true,
    this.onboardingCompleted = false,
  });

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    return UserProfile(
      id: map['id'] as int?,
      name: map['name'] as String? ?? '',
      email: map['email'] as String? ?? '',
      passwordHash: map['password_hash'] as String? ?? '',
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
      age: map['age'] as int?,
      gender: map['gender'] as String?,
      weightKg: map['weight_kg'] is num
          ? (map['weight_kg'] as num).toDouble()
          : null,
      activityLevel: map['activity_level'] as String?,
      isActive: (map['is_active'] as int? ?? 1) == 1,
      onboardingCompleted: (map['onboarding_completed'] as int? ?? 0) == 1,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'email': email,
      'password_hash': passwordHash,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      if (age != null) 'age': age,
      if (gender != null) 'gender': gender,
      if (weightKg != null) 'weight_kg': weightKg,
      if (activityLevel != null) 'activity_level': activityLevel,
      'is_active': isActive ? 1 : 0,
      'onboarding_completed': onboardingCompleted ? 1 : 0,
    };
  }
}
