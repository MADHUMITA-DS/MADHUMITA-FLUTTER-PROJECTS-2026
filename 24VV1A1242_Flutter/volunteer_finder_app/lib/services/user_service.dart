import '../models/app_user.dart';
import '../models/volunteer_profile.dart';
import 'auth_exception.dart';
import 'database_store.dart';

class UserService {
  final DatabaseStore _store;

  UserService(this._store);

  AppUser? getCurrentUser() => _store.currentUser;

  AppUser? getUser(String uid) => _store.users[uid];

  VolunteerProfile? getVolunteerProfile(String uid) =>
      _store.volunteerProfiles[uid];

  Future<AppUser> updateUser({
    required String uid,
    required String name,
    required String phone,
    required String location,
    String avatar = '',
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final current = _store.users[uid];
    if (current == null) {
      throw const AuthException('User not found.');
    }
    final updated = current.copyWith(
      name: name.trim(),
      phone: phone.trim(),
      location: location.trim(),
      avatar: avatar,
      updatedAt: DateTime.now(),
    );
    _store.users[uid] = updated;
    final profile = _store.volunteerProfiles[uid];
    if (profile != null) {
      _store.volunteerProfiles[uid] = profile.copyWith(
        name: updated.name,
        phone: updated.phone,
        location: updated.location,
        avatar: avatar.isEmpty ? profile.avatar : avatar,
        updatedAt: updated.updatedAt,
      );
    }
    _store.refresh();
    return updated;
  }

  Future<VolunteerProfile> updateVolunteerProfile({
    required String volunteerId,
    String? name,
    String? phone,
    String? location,
    String? avatar,
    List<String>? skills,
    String? experience,
    String? about,
    List<String>? languages,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final profile = _store.volunteerProfiles[volunteerId];
    if (profile == null) {
      throw const AuthException('Volunteer profile not found.');
    }
    final updated = profile.copyWith(
      name: name,
      phone: phone,
      location: location,
      avatar: avatar,
      skills: skills,
      experience: experience,
      about: about,
      languages: languages,
      updatedAt: DateTime.now(),
    );
    _store.volunteerProfiles[volunteerId] = updated;

    final user = _store.users[volunteerId];
    if (user != null && (name != null || phone != null || location != null || avatar != null)) {
      _store.users[volunteerId] = user.copyWith(
        name: name,
        phone: phone,
        location: location,
        avatar: avatar,
        updatedAt: updated.updatedAt,
      );
    }
    _store.refresh();
    return updated;
  }
}