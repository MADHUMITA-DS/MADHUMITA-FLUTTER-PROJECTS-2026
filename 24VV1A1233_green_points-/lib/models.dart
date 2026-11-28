class AppUser {
  AppUser({
    required this.uid,
    required this.fullName,
    required this.email,
    required this.photoUrl,
    required this.createdAt,
    this.availablePoints = 0,
    this.lifetimePoints = 0,
    this.totalPointsSpent = 0,
    this.level = 1,
    this.isAdmin = false,
    this.achievements = const [],
    this.notificationPreferences = const {'push': true, 'email': true},
  });

  final String uid;
  final String fullName;
  final String email;
  final String photoUrl;
  final DateTime createdAt;
  final int availablePoints;
  final int lifetimePoints;
  final int totalPointsSpent;
  final int level;
  final bool isAdmin;
  final List<String> achievements;
  final Map<String, bool> notificationPreferences;

  AppUser copyWith({
    String? uid,
    String? fullName,
    String? email,
    String? photoUrl,
    DateTime? createdAt,
    int? availablePoints,
    int? lifetimePoints,
    int? totalPointsSpent,
    int? level,
    bool? isAdmin,
    List<String>? achievements,
    Map<String, bool>? notificationPreferences,
  }) {
    return AppUser(
      uid: uid ?? this.uid,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      photoUrl: photoUrl ?? this.photoUrl,
      createdAt: createdAt ?? this.createdAt,
      availablePoints: availablePoints ?? this.availablePoints,
      lifetimePoints: lifetimePoints ?? this.lifetimePoints,
      totalPointsSpent: totalPointsSpent ?? this.totalPointsSpent,
      level: level ?? this.level,
      isAdmin: isAdmin ?? this.isAdmin,
      achievements: achievements ?? this.achievements,
      notificationPreferences:
          notificationPreferences ?? this.notificationPreferences,
    );
  }
}

class AppActivity {
  const AppActivity({
    required this.id,
    required this.title,
    required this.category,
    required this.description,
    required this.points,
    required this.verification,
    required this.icon,
    required this.timeEstimate,
    required this.isSelfReportAllowed,
    required this.dailyLimit,
  });

  final String id;
  final String title;
  final String category;
  final String description;
  final int points;
  final String verification;
  final String icon;
  final String timeEstimate;
  final bool isSelfReportAllowed;
  final int dailyLimit;
}

class ActivitySubmission {
  ActivitySubmission({
    required this.id,
    required this.activityId,
    required this.userId,
    required this.activityTitle,
    required this.date,
    required this.description,
    required this.status,
    this.photoUrl,
    this.adminFeedback,
  });

  final String id;
  final String activityId;
  final String userId;
  final String activityTitle;
  final DateTime date;
  final String description;
  final String status;
  final String? photoUrl;
  final String? adminFeedback;

  ActivitySubmission copyWith({
    String? id,
    String? activityId,
    String? userId,
    String? activityTitle,
    DateTime? date,
    String? description,
    String? status,
    String? photoUrl,
    String? adminFeedback,
  }) {
    return ActivitySubmission(
      id: id ?? this.id,
      activityId: activityId ?? this.activityId,
      userId: userId ?? this.userId,
      activityTitle: activityTitle ?? this.activityTitle,
      date: date ?? this.date,
      description: description ?? this.description,
      status: status ?? this.status,
      photoUrl: photoUrl ?? this.photoUrl,
      adminFeedback: adminFeedback ?? this.adminFeedback,
    );
  }
}

class Reward {
  const Reward({
    required this.id,
    required this.name,
    required this.description,
    required this.points,
    required this.category,
    required this.isAvailable,
    required this.stock,
    required this.image,
  });

  final String id;
  final String name;
  final String description;
  final int points;
  final String category;
  final bool isAvailable;
  final int stock;
  final String image;
}

class Redemption {
  const Redemption({
    required this.id,
    required this.rewardId,
    required this.rewardName,
    required this.points,
    required this.date,
    required this.status,
    this.couponCode,
  });

  final String id;
  final String rewardId;
  final String rewardName;
  final int points;
  final DateTime date;
  final String status;
  final String? couponCode;
}

class ImpactPoint {
  const ImpactPoint({required this.label, required this.value});

  final String label;
  final double value;
}

class Challenge {
  const Challenge({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.reward,
    required this.progress,
    required this.target,
    required this.status,
  });

  final String id;
  final String title;
  final String description;
  final String icon;
  final int reward;
  final int progress;
  final int target;
  final String status;
}

class Achievement {
  const Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.points,
    required this.isUnlocked,
    required this.progress,
    required this.goal,
  });

  final String id;
  final String title;
  final String description;
  final int points;
  final bool isUnlocked;
  final int progress;
  final int goal;
}

class LeaderboardEntry {
  const LeaderboardEntry({
    required this.name,
    required this.points,
    required this.rank,
    required this.avatar,
  });

  final String name;
  final int points;
  final int rank;
  final String avatar;
}

class NotificationItem {
  const NotificationItem({
    required this.id,
    required this.title,
    required this.message,
    required this.time,
    required this.isRead,
  });

  final String id;
  final String title;
  final String message;
  final String time;
  final bool isRead;
}

class TransactionItem {
  const TransactionItem({
    required this.id,
    required this.type,
    required this.amount,
    required this.details,
    required this.date,
    required this.status,
  });

  final String id;
  final String type;
  final int amount;
  final String details;
  final String date;
  final String status;
}
