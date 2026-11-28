import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supabase;

import '../models/user.dart' as app_user;
import '../data/mock_data.dart';
import '../services/storage_service.dart';

class AuthProvider extends ChangeNotifier {
  app_user.User? _user;
  bool _isLoading = false;
  String? _error;

  final supabase.SupabaseClient _supabase = supabase.Supabase.instance.client;

  app_user.User? get user => _user;
  bool get isLoading => _isLoading;
  bool get isLoggedIn => _user != null;
  bool get isGuest => _user?.isGuest ?? false;
  String? get error => _error;

  // Initialize authentication state
  Future<void> init() async {
    try {
      final session = _supabase.auth.currentSession;

      if (session != null) {
        final supabaseUser = session.user;

        _user = _createAppUser(supabaseUser);

        await StorageService.setLoggedIn(true);
        await StorageService.saveUser(_user!.toMap());

        notifyListeners();
      }
    } catch (e) {
      _error = 'Unable to restore login session';
      notifyListeners();
    }
  }

  // Login using Supabase Authentication
  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _supabase.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );

      final supabaseUser = response.user;

      if (supabaseUser == null) {
        _error = 'Login failed. Please try again.';
        return false;
      }

      _user = _createAppUser(supabaseUser);

      await StorageService.setLoggedIn(true);
      await StorageService.saveUser(_user!.toMap());

      return true;
    } on supabase.AuthException catch (e) {
      _error = e.message;
      return false;
    } catch (e) {
      _error = 'Something went wrong. Please try again.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Register using Supabase Authentication
  Future<bool> register(
    String name,
    String email,
    String phone,
    String password,
  ) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _supabase.auth.signUp(
        email: email.trim(),
        password: password,
        data: {'full_name': name.trim(), 'phone': phone.trim()},
      );

      final supabaseUser = response.user;

      if (supabaseUser == null) {
        _error = 'Registration failed. Please try again.';
        return false;
      }

      // If email confirmation is disabled,
      // Supabase creates a session immediately.
      if (response.session != null) {
        _user = _createAppUser(supabaseUser);

        await StorageService.setLoggedIn(true);
        await StorageService.saveUser(_user!.toMap());

        return true;
      }

      // Email confirmation is enabled
      _error = 'Registration successful. Please verify your email before logging in.';
      return false;
    } on supabase.AuthException catch (e) {
      _error = e.message;
      return false;
    } catch (e) {
      _error = 'Something went wrong. Please try again.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Continue as Guest
  void continueAsGuest() {
    _error = null;
    _user = MockData.guestUser;
    notifyListeners();
  }

  // Logout
  Future<void> logout() async {
    try {
      if (!isGuest) {
        await _supabase.auth.signOut();
      }
    } catch (_) {
      // Continue logout even if Supabase sign-out fails.
    }

    _user = null;

    await StorageService.setLoggedIn(false);
    await StorageService.saveUser({});

    notifyListeners();
  }

  // Update profile
  Future<void> updateProfile({
    String? name,
    String? phone,
    String? location,
  }) async {
    if (_user == null) return;

    _user = _user!.copyWith(fullName: name, phone: phone, location: location);

    await StorageService.saveUser(_user!.toMap());

    // Update Supabase metadata for real users
    if (!isGuest) {
      try {
        await _supabase.auth.updateUser(
          supabase.UserAttributes(
            data: {
              'full_name': _user!.fullName,
              'phone': _user!.phone,
              'location': _user!.location,
            },
          ),
        );
      } catch (_) {
        // Local profile remains updated.
      }
    }

    notifyListeners();
  }

  // Convert Supabase User to our application's User model
  app_user.User _createAppUser(supabase.User supabaseUser) {
    final metadata = supabaseUser.userMetadata ?? {};

    return app_user.User(
      id: supabaseUser.id,
      fullName: metadata['full_name']?.toString() ?? 'User',
      email: supabaseUser.email ?? '',
      phone: metadata['phone']?.toString() ?? '',
      location: metadata['location']?.toString(),
      createdAt: DateTime.tryParse(supabaseUser.createdAt) ?? DateTime.now(),
    );
  }
}
