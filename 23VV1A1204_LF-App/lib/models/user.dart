class User {
  final String id;
  final String fullName;
  final String email;
  final String? phone;
  final String? imagePath;
  final String? location;
  final DateTime createdAt;
  final bool isGuest;

  User({
    required this.id,
    required this.fullName,
    required this.email,
    this.phone,
    this.imagePath,
    this.location,
    required this.createdAt,
    this.isGuest = false,
  });

  User copyWith({
    String? id,
    String? fullName,
    String? email,
    String? phone,
    String? imagePath,
    String? location,
    DateTime? createdAt,
    bool? isGuest,
  }) {
    return User(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      imagePath: imagePath ?? this.imagePath,
      location: location ?? this.location,
      createdAt: createdAt ?? this.createdAt,
      isGuest: isGuest ?? this.isGuest,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'fullName': fullName,
      'email': email,
      'phone': phone,
      'imagePath': imagePath,
      'location': location,
      'createdAt': createdAt.toIso8601String(),
      'isGuest': isGuest,
    };
  }

  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      id: map['id'] ?? '',
      fullName: map['fullName'] ?? '',
      email: map['email'] ?? '',
      phone: map['phone'],
      imagePath: map['imagePath'],
      location: map['location'],
      createdAt: DateTime.parse(map['createdAt']),
      isGuest: map['isGuest'] ?? false,
    );
  }
}
