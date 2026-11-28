class LocalUser {
  final String id;
  final String name;
  final String email;
  final String phone;

  const LocalUser({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
  });

  factory LocalUser.fromMap(Map<String, Object?> map) {
    return LocalUser(
      id: map['id'] as String,
      name: map['name'] as String,
      email: map['email'] as String,
      phone: (map['phone'] as String?) ?? '',
    );
  }

  Map<String, Object?> toMap() => {
    'id': id,
    'name': name,
    'email': email,
    'phone': phone,
  };
}
