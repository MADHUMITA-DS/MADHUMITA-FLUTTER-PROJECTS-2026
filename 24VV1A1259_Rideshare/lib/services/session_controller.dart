import 'package:flutter/foundation.dart';

class SessionController extends ChangeNotifier {
  SessionController._();

  static final SessionController instance = SessionController._();

  bool _isAuthenticated = false;
  String? _userId;
  String? _email;

  bool get isAuthenticated => _isAuthenticated;
  String? get userId => _isAuthenticated ? _userId : null;
  String? get email => _email;

  void signIn({required String email, required String userId}) {
    _email = email.trim();
    _userId = userId;
    _isAuthenticated = true;
    notifyListeners();
  }

  void signOut() {
    _userId = null;
    _email = null;
    _isAuthenticated = false;
    notifyListeners();
  }
}
