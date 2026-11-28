class VolunteerProfile {
  final String volunteerId;
  final String name;
  final String email;
  final String phone;
  final String location;
  final String avatar;
  final List<String> skills;
  final String experience;
  final String about;
  final List<String> languages;
  final DateTime createdAt;
  final DateTime updatedAt;

  const VolunteerProfile({
    required this.volunteerId,
    required this.name,
    required this.email,
    required this.phone,
    required this.location,
    this.avatar = '',
    this.skills = const [],
    this.experience = '',
    this.about = '',
    this.languages = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  String get displayAvatar =>
      avatar.isEmpty ? '' : avatar;

  VolunteerProfile copyWith({
    String? name,
    String? phone,
    String? location,
    String? avatar,
    List<String>? skills,
    String? experience,
    String? about,
    List<String>? languages,
    DateTime? updatedAt,
  }) {
    return VolunteerProfile(
      volunteerId: volunteerId,
      name: name ?? this.name,
      email: email,
      phone: phone ?? this.phone,
      location: location ?? this.location,
      avatar: avatar ?? this.avatar,
      skills: skills ?? this.skills,
      experience: experience ?? this.experience,
      about: about ?? this.about,
      languages: languages ?? this.languages,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  int get completion {
    var score = 0;
    if (name.trim().isNotEmpty) score += 15;
    if (phone.trim().isNotEmpty) score += 10;
    if (location.trim().isNotEmpty) score += 10;
    if (skills.isNotEmpty) score += 20;
    if (experience.trim().isNotEmpty) score += 15;
    if (about.trim().isNotEmpty) score += 15;
    if (languages.isNotEmpty) score += 15;
    return score.clamp(0, 100);
  }
}