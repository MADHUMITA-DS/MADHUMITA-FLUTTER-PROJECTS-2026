import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:firebase_core/firebase_core.dart' as firebase_core;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/auth_repository.dart';
import '../data/repositories/user_repository.dart';
import '../models/enums.dart';
import '../models/user.dart';

class AuthState {
  const AuthState({
    this.profile,
    this.isLoading = false,
    this.message,
    this.info,
  });

  /// Signed-in app user (caregiver or senior).
  final User? profile;

  final bool isLoading;

  /// Error copy shown in the error banner.
  final String? message;

  /// Positive note (e.g. "Linked to your senior").
  final String? info;

  bool get isAuthenticated => profile != null;

  AuthState copyWith({
    User? profile,
    bool? isLoading,
    String? message,
    String? info,
    bool clearMessage = false,
    bool clearInfo = false,
  }) {
    return AuthState(
      profile: profile ?? this.profile,
      isLoading: isLoading ?? this.isLoading,
      message: clearMessage ? null : (message ?? this.message),
      info: clearInfo ? null : (info ?? this.info),
    );
  }
}

class AuthController extends StateNotifier<AuthState> {
  AuthController(this._authRepository, this._userRepository)
      : super(const AuthState());

  final AuthRepository _authRepository;
  final UserRepository _userRepository;

  /// Registers the current caller (caregiver or senior). Seniors never hit
  /// this in the UI, but the API stays symmetric for the sign-in story.
  Future<void> createAccount({
    required String name,
    required String email,
    required String password,
    required UserRole role,
  }) async {
    _setLoading();
    try {
      final user = await _timeout(
        () => _authRepository.createAccount(
          name: name,
          email: email,
          password: password,
        ),
      );
      final profile = User(
        uid: user.uid,
        name: name.trim(),
        role: role,
        email: email.trim(),
        createdAt: DateTime.now(),
      );
      state = AuthState(profile: profile);
      try {
        await _userRepository.createUser(profile);
      } catch (e) {
        // Auth succeeded; a blocked Firestore write must not freeze the UI.
        state = AuthState(
          profile: profile,
          info: _friendlyError(e),
        );
      }
    } catch (e) {
      state = AuthState(message: _friendlyError(e));
    }
  }

  /// Signs an existing user (caregiver or senior) into their account.
  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    _setLoading();
    try {
      final user = await _timeout(
        () => _authRepository.signInWithEmail(
          email: email,
          password: password,
        ),
      );
      User profile;
      try {
        profile = await _userRepository.fetchUser(user.uid) ??
            _profileFromAuth(user);
      } catch (_) {
        // Profile can't be read (locked rules) — build one from auth.
        profile = _profileFromAuth(user);
      }
      state = AuthState(profile: profile);
      try {
        await _userRepository.createUser(profile);
      } catch (e) {
        // Auth succeeded; a blocked Firestore write must not freeze the UI.
        state = AuthState(
          profile: profile,
          info: _friendlyError(e),
        );
      }
    } catch (e) {
      state = AuthState(message: _friendlyError(e));
    }
  }

  /// Lets a signed-in caregiver create the senior's account and links them
  /// together immediately. The senior can then simply sign in.
  ///
  /// Firebase Auth allows one active session per process, so we briefly switch
  /// sessions: sign out the caregiver -> create the senior -> sign back in as
  /// the caregiver. [caregiverPassword] is used to restore the session.
  Future<void> createSeniorForCaregiver({
    required String seniorName,
    required String seniorEmail,
    required String seniorPassword,
    required String caregiverPassword,
  }) async {
    final caregiver = state.profile;
    if (caregiver == null) {
      state = AuthState(message: 'Sign in as a caregiver first.');
      return;
    }
    if (caregiver.role != UserRole.caregiver) {
      state = AuthState(message: 'Only caregivers can set up senior accounts.');
      return;
    }

    state = state.copyWith(isLoading: true, clearMessage: true, clearInfo: true);
    try {
      // 1. Release the caregiver session.
      await _authRepository.signOut();

      // 2. Create the senior's auth account + profile, pre-linked.
      final seniorUser = await _timeout(
        () => _authRepository.createAccount(
          name: seniorName,
          email: seniorEmail,
          password: seniorPassword,
        ),
      );
      final seniorProfile = User(
        uid: seniorUser.uid,
        name: seniorName.trim(),
        role: UserRole.senior,
        email: seniorEmail.trim(),
        linkedUids: [caregiver.uid],
        createdAt: DateTime.now(),
      );
      await _userRepository.createUser(seniorProfile);

      // 3. Restore the caregiver session and link them back.
      await _authRepository.signOut();
      await _authRepository.signInWithEmail(
        email: caregiver.email,
        password: caregiverPassword,
      );
      await _userRepository.addLinkedUid(
        uid: caregiver.uid,
        linkedUid: seniorUser.uid,
      );

      final updatedProfile = await _userRepository.fetchUser(caregiver.uid);
      state = AuthState(
        profile: updatedProfile ?? caregiver,
        info: 'Linked to $seniorName. They can now sign in.',
      );
    } catch (e) {
      await _restoreCaregiverSession(caregiver, caregiverPassword);
      state = AuthState(message: _friendlyError(e));
    }
  }

  Future<void> _restoreCaregiverSession(
    User caregiver,
    String caregiverPassword,
  ) async {
    try {
      await _authRepository.signOut();
      await _authRepository.signInWithEmail(
        email: caregiver.email,
        password: caregiverPassword,
      );
    } catch (_) {
      // Nothing safe to do; the user can sign in again from the form.
    }
  }

  Future<void> signOut() async {
    await _authRepository.signOut();
    state = const AuthState();
  }

  /// Updates the in-memory profile after a local field change (e.g.
  /// notification prefs) without re-fetching from Firestore.
  void updateProfile(User updated) {
    state = state.copyWith(profile: updated);
  }

  void clearFeedback() {
    state = state.copyWith(clearMessage: true, clearInfo: true);
  }

  User _profileFromAuth(firebase_auth.User user) {
    return User(
      uid: user.uid,
      name: user.displayName ?? '',
      email: user.email ?? '',
      createdAt: DateTime.now(),
    );
  }

  void _setLoading() {
    state = const AuthState(isLoading: true);
  }

  /// Guarantees a request can never hang the UI forever on a "Please wait…"
  /// spinner. On timeout it throws, which the callers map to a clear message.
  Future<T> _timeout<T>(Future<T> Function() action) {
    return action().timeout(
      const Duration(seconds: 20),
      onTimeout: () => throw TimeoutException('The request timed out'),
    );
  }

  String _friendlyError(Object error) {
    if (error is firebase_auth.FirebaseAuthException) {
      return switch (error.code) {
        'invalid-credential' || 'wrong-password' || 'user-not-found' =>
          _isSignedInAsSenior()
              ? 'No account found. Ask a family member to create one for you.'
              : 'Incorrect email or password. Try again.',
        'email-already-in-use' =>
          'That email already has an account. Try signing in instead.',
        'weak-password' => 'Password must be at least 6 characters.',
        'invalid-email' => 'Please enter a valid email address.',
        'operation-not-allowed' =>
          'Email/password sign-in is not enabled yet. Enable it in Firebase '
              'Console under Authentication \u2192 Sign-in method.',
        'too-many-requests' => 'Too many attempts. Please wait a bit and '
            'try again.',
        'network-request-failed' =>
          'No internet connection. Check and try again.',
        'user-disabled' => 'This account has been disabled.',
        _ => 'Something went wrong. Please try again.',
      };
    }
    if (error is TimeoutException) {
      return 'The server is taking too long to respond. Please try again.';
    }
    if (error is firebase_core.FirebaseException) {
      return switch (error.code) {
        'permission-denied' || 'permission-denied-fetch' =>
          'Cloud Firestore rules are blocking access. In Firebase Console '
              'open Firestore Database \u2192 Rules and give read/write access '
              'for now.',
        'unavailable' || 'deadline-exceeded' || 'resource-exhausted' =>
          'Firebase is a little busy right now. Please try again.',
        _ => 'Something went wrong. Please try again.',
      };
    }
    return 'Something went wrong. Please try again.';
  }

  bool _isSignedInAsSenior() => state.profile?.role == UserRole.senior;
}

final authControllerProvider =
    StateNotifierProvider<AuthController, AuthState>(
  (ref) => AuthController(
    ref.watch(authRepositoryProvider),
    ref.watch(userRepositoryProvider),
  ),
);

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(),
);

final userRepositoryProvider = Provider<UserRepository>(
  (ref) => UserRepository(),
);