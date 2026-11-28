/// The two kinds of people who can use the app.
enum UserRole { user, admin }

extension UserRoleInfo on UserRole {
  String get label => this == UserRole.admin ? 'Admin' : 'User';

  String get description => this == UserRole.admin
      ? 'Manages users, areas, buses and requests'
      : 'Tracks recycling and requests pickups';
}

/// A person using the app (either a normal user or an admin).
///
/// This is a plain Dart class. It is kept inside a list in memory while the
/// app is running - nothing is written to a database.
class User {
  final String id;
  String fullName;
  String email;
  String phone;
  String address;
  String area;
  String password;
  UserRole role;

  /// Recycling points collected by this user.
  int points;

  /// Total kilograms of waste this user has recycled.
  double totalWasteKg;

  /// Total pickup requests created by this user.
  int pickupCount;

  /// Admins can deactivate a user (local demo behaviour only).
  bool isActive;

  User({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.address,
    required this.area,
    required this.password,
    this.role = UserRole.user,
    this.points = 0,
    this.totalWasteKg = 0,
    this.pickupCount = 0,
    this.isActive = true,
  });

  /// Name used in greetings such as "Hello, Ananya".
  String get shortName {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'User';
    return parts.first;
  }

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    final first = parts.isEmpty || parts.first.isEmpty ? 'U' : parts.first[0];
    final last = parts.length > 1 ? parts.last[0] : '';
    return '$first$last'.toUpperCase();
  }

  bool get isAdmin => role == UserRole.admin;

  User copyWith({
    String? fullName,
    String? email,
    String? phone,
    String? address,
    String? area,
    String? password,
    UserRole? role,
    int? points,
    double? totalWasteKg,
    int? pickupCount,
    bool? isActive,
  }) {
    return User(
      id: id,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      area: area ?? this.area,
      password: password ?? this.password,
      role: role ?? this.role,
      points: points ?? this.points,
      totalWasteKg: totalWasteKg ?? this.totalWasteKg,
      pickupCount: pickupCount ?? this.pickupCount,
      isActive: isActive ?? this.isActive,
    );
  }
}
