import '../models/models.dart';
import '../repositories/user_repository.dart';

/// Authentication Service providing high-level auth calls to UI
class AuthService {
  static final UserRepository _userRepo = UserRepository();

  static Future<bool> isLoggedIn() async {
    return await _userRepo.isLoggedIn();
  }

  static Future<bool> isOnboardingCompleted() async {
    return await _userRepo.isOnboardingCompleted();
  }

  static Future<void> setOnboardingCompleted(bool completed) async {
    await _userRepo.setOnboardingCompleted(completed);
  }

  static Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
    String avatarEmoji = '🌱',
  }) async {
    return await _userRepo.register(
      name: name,
      email: email,
      password: password,
      avatarEmoji: avatarEmoji,
    );
  }

  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    return await _userRepo.login(email: email, password: password);
  }

  static Future<Map<String, dynamic>> demoLogin() async {
    return await _userRepo.demoLogin();
  }

  static Future<void> logout() async {
    await _userRepo.logout();
  }

  static Future<UserProfile?> getCurrentProfile() async {
    return await _userRepo.getActiveUserProfile();
  }
}
