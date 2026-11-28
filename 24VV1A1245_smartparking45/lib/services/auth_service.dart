import '../data/mock_data.dart';
import '../models/user.dart';

class AuthService {
  User? _currentUser;

  User? get currentUser => _currentUser;

  Future<User> login({required String email, required String password}) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    _currentUser = MockData.currentUser;
    return _currentUser!;
  }

  Future<User> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    _currentUser = MockData.currentUser.copyWith(
      name: name,
      email: email,
      phone: phone,
    );
    return _currentUser!;
  }

  Future<void> logout() async {
    _currentUser = null;
  }
}
