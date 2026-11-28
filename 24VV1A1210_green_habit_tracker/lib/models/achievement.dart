/// Gamified tiered achievement model
class Achievement {
  final String id;
  final String title;
  final String description;
  final String emoji;
  final int requiredProgress;
  final String tier; // bronze, silver, gold, emerald
  final int xpReward;
  final String category; // general, streaks, category, master
  final bool unlocked;
  final DateTime? unlockedDate;

  const Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.emoji,
    required this.requiredProgress,
    this.tier = 'bronze',
    this.xpReward = 50,
    this.category = 'general',
    this.unlocked = false,
    this.unlockedDate,
  });

  Achievement copyWith({
    bool? unlocked,
    DateTime? unlockedDate,
  }) {
    return Achievement(
      id: id,
      title: title,
      description: description,
      emoji: emoji,
      requiredProgress: requiredProgress,
      tier: tier,
      xpReward: xpReward,
      category: category,
      unlocked: unlocked ?? this.unlocked,
      unlockedDate: unlockedDate ?? this.unlockedDate,
    );
  }

  factory Achievement.fromJson(Map<String, dynamic> json) {
    return Achievement(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      emoji: json['emoji'] as String,
      requiredProgress: json['requiredProgress'] as int,
      tier: json['tier'] as String? ?? 'bronze',
      xpReward: json['xpReward'] as int? ?? 50,
      category: json['category'] as String? ?? 'general',
      unlocked: json['unlocked'] as bool? ?? false,
      unlockedDate: json['unlockedDate'] != null ? DateTime.tryParse(json['unlockedDate'] as String) : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'emoji': emoji,
    'requiredProgress': requiredProgress,
    'tier': tier,
    'xpReward': xpReward,
    'category': category,
    'unlocked': unlocked,
    'unlockedDate': unlockedDate?.toIso8601String(),
  };
}

/// Predefined list of high-grade achievements
class AchievementDefinitions {
  static const List<Achievement> all = [
    Achievement(
      id: 'first_step',
      title: 'First Step',
      description: 'Complete your first eco-friendly action',
      emoji: '🌱',
      requiredProgress: 1,
      tier: 'bronze',
      xpReward: 50,
      category: 'general',
    ),
    Achievement(
      id: '7_day_streak',
      title: 'Consistency Spark',
      description: 'Maintain an uninterrupted 7-day habit streak',
      emoji: '🔥',
      requiredProgress: 7,
      tier: 'silver',
      xpReward: 100,
      category: 'streaks',
    ),
    Achievement(
      id: '30_day_streak',
      title: 'Unstoppable Flame',
      description: 'Achieve a continuous 30-day green habit streak',
      emoji: '🌟',
      requiredProgress: 30,
      tier: 'gold',
      xpReward: 250,
      category: 'streaks',
    ),
    Achievement(
      id: 'green_champion',
      title: 'Green Champion',
      description: 'Log 50 total completed eco habit actions',
      emoji: '🌳',
      requiredProgress: 50,
      tier: 'silver',
      xpReward: 150,
      category: 'general',
    ),
    Achievement(
      id: 'eco_warrior',
      title: 'Eco Warrior',
      description: 'Complete 100 verified eco actions across all categories',
      emoji: '🌎',
      requiredProgress: 100,
      tier: 'gold',
      xpReward: 300,
      category: 'general',
    ),
    Achievement(
      id: 'water_saver',
      title: 'Aqua Guardian',
      description: 'Complete 25 water-conservation habits',
      emoji: '💧',
      requiredProgress: 25,
      tier: 'silver',
      xpReward: 120,
      category: 'category',
    ),
    Achievement(
      id: 'recycling_hero',
      title: 'Recycling Virtuoso',
      description: 'Complete 25 waste reduction & recycling tasks',
      emoji: '♻️',
      requiredProgress: 25,
      tier: 'silver',
      xpReward: 120,
      category: 'category',
    ),
    Achievement(
      id: 'clean_commuter',
      title: 'Clean Commuter',
      description: 'Complete 20 walk, cycle, or transit habits',
      emoji: '🚲',
      requiredProgress: 20,
      tier: 'silver',
      xpReward: 120,
      category: 'category',
    ),
    Achievement(
      id: 'energy_master',
      title: 'Energy Virtuoso',
      description: 'Complete 20 energy-saving conservation actions',
      emoji: '⚡',
      requiredProgress: 20,
      tier: 'silver',
      xpReward: 120,
      category: 'category',
    ),
    Achievement(
      id: 'earth_guardian',
      title: 'Earth Mastermind',
      description: 'Offset a total of 100 kg of CO₂ emissions',
      emoji: '👑',
      requiredProgress: 100,
      tier: 'emerald',
      xpReward: 500,
      category: 'master',
    ),
  ];

  static Achievement? byId(String id) {
    try {
      return all.firstWhere((a) => a.id == id);
    } catch (_) {
      return null;
    }
  }
}
