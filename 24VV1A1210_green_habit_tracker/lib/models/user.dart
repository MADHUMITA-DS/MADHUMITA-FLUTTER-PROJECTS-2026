/// User account entity stored in SQLite users table.
class UserAccount {
  final String id;
  final String email;
  final String name;
  final String passwordHash;
  final String avatarEmoji;
  final int xp;
  final DateTime createdAt;
  final DateTime updatedAt;

  UserAccount({
    required this.id,
    required this.email,
    required this.name,
    required this.passwordHash,
    this.avatarEmoji = '🌱',
    this.xp = 0,
    required this.createdAt,
    DateTime? updatedAt,
  }) : updatedAt = updatedAt ?? createdAt;

  String get password => passwordHash;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'email': email.toLowerCase().trim(),
      'name': name.trim(),
      'password_hash': passwordHash,
      'avatar_emoji': avatarEmoji,
      'xp': xp,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory UserAccount.fromMap(Map<String, dynamic> map) {
    return UserAccount(
      id: map['id'] as String,
      email: map['email'] as String,
      name: map['name'] as String,
      passwordHash: (map['password_hash'] as String?) ?? '',
      avatarEmoji: (map['avatar_emoji'] as String?) ?? '🌱',
      xp: (map['xp'] as int?) ?? 0,
      createdAt: DateTime.tryParse((map['created_at'] as String?) ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse((map['updated_at'] as String?) ?? '') ?? DateTime.now(),
    );
  }

  // JSON compatibility
  factory UserAccount.fromJson(Map<String, dynamic> json) {
    return UserAccount(
      id: json['id'] as String,
      email: json['email'] as String,
      name: json['name'] as String,
      passwordHash: (json['password'] as String?) ?? (json['password_hash'] as String?) ?? '',
      avatarEmoji: json['avatarEmoji'] as String? ?? '🌱',
      xp: json['xp'] as int? ?? 0,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'email': email,
    'name': name,
    'password': passwordHash,
    'avatarEmoji': avatarEmoji,
    'xp': xp,
    'createdAt': createdAt.toIso8601String(),
  };

  UserAccount copyWith({
    String? id,
    String? email,
    String? name,
    String? passwordHash,
    String? avatarEmoji,
    int? xp,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserAccount(
      id: id ?? this.id,
      email: email ?? this.email,
      name: name ?? this.name,
      passwordHash: passwordHash ?? this.passwordHash,
      avatarEmoji: avatarEmoji ?? this.avatarEmoji,
      xp: xp ?? this.xp,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

/// User profile view model for UI presentation
class UserProfile {
  final String id;
  final String name;
  final String email;
  final String avatarEmoji;
  final int xp;
  final List<String> unlockedAchievements;
  final bool onboardingComplete;
  final bool isLoggedIn;

  UserProfile({
    this.id = '',
    required this.name,
    this.email = 'eco.warrior@greenhabit.app',
    this.avatarEmoji = '🌱',
    this.xp = 0,
    this.unlockedAchievements = const [],
    this.onboardingComplete = false,
    this.isLoggedIn = false,
  });

  int get level => (xp ~/ 100) + 1;
  int get currentLevelBaseXP => (level - 1) * 100;
  int get xpInCurrentLevel => xp - currentLevelBaseXP;
  int get xpForNextLevel => (level * 100) - xp;
  double get levelProgress => (xpInCurrentLevel / 100.0).clamp(0.0, 1.0);

  String get rankTitle {
    if (level <= 1) return 'Eco Novice';
    if (level <= 3) return 'Green Scout';
    if (level <= 5) return 'Planet Ranger';
    if (level <= 8) return 'Sustainability Hero';
    return 'Earth Guardian 🌍';
  }

  UserProfile copyWith({
    String? id,
    String? name,
    String? email,
    String? avatarEmoji,
    int? xp,
    List<String>? unlockedAchievements,
    bool? onboardingComplete,
    bool? isLoggedIn,
  }) {
    return UserProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      avatarEmoji: avatarEmoji ?? this.avatarEmoji,
      xp: xp ?? this.xp,
      unlockedAchievements: unlockedAchievements ?? this.unlockedAchievements,
      onboardingComplete: onboardingComplete ?? this.onboardingComplete,
      isLoggedIn: isLoggedIn ?? this.isLoggedIn,
    );
  }

  factory UserProfile.fromUser(UserAccount user, {List<String> achievements = const [], bool onboarding = true}) {
    return UserProfile(
      id: user.id,
      name: user.name,
      email: user.email,
      avatarEmoji: user.avatarEmoji,
      xp: user.xp,
      unlockedAchievements: achievements,
      onboardingComplete: onboarding,
      isLoggedIn: true,
    );
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      name: json['name'] as String? ?? 'Eco Pioneer',
      email: json['email'] as String? ?? 'eco.warrior@greenhabit.app',
      avatarEmoji: json['avatarEmoji'] as String? ?? '🌱',
      xp: json['xp'] as int? ?? 0,
      unlockedAchievements: List<String>.from((json['unlockedAchievements'] as List?) ?? []),
      onboardingComplete: json['onboardingComplete'] as bool? ?? false,
      isLoggedIn: json['isLoggedIn'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'email': email,
    'avatarEmoji': avatarEmoji,
    'xp': xp,
    'unlockedAchievements': unlockedAchievements,
    'onboardingComplete': onboardingComplete,
    'isLoggedIn': isLoggedIn,
  };
}
