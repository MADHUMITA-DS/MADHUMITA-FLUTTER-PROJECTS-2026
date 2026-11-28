class AppUser {
  final String uid;
  final String name;
  final String email;
  final String phone;
  final String location;
  final String role;
  final String avatar;
  final DateTime createdAt;
  final DateTime updatedAt;

  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.phone,
    required this.location,
    required this.role,
    this.avatar = '',
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isVolunteer => role == 'volunteer';
  bool get isRequester => role == 'requester';

  AppUser copyWith({
    String? name,
    String? email,
    String? phone,
    String? location,
    String? avatar,
    DateTime? updatedAt,
  }) {
    return AppUser(
      uid: uid,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      location: location ?? this.location,
      role: role,
      avatar: avatar ?? this.avatar,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}