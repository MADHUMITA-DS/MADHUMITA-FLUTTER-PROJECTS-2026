import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/app_user.dart';
import '../models/volunteer_profile.dart';
import 'auth_exception.dart';
import 'database_store.dart';

class AuthService {
  final DatabaseStore _store;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  AuthService(this._store);

  AppUser? get currentUser => _store.currentUser;

  Future<AppUser> login({
    required String email,
    required String password,
  }) async {
    try {
      final normalized = email.trim().toLowerCase();
      if (normalized.isEmpty) {
        throw const AuthException('Please enter your email address.');
      }
      if (password.isEmpty) {
        throw const AuthException('Please enter your password.');
      }
      // Check locally stored accounts first (works without Firebase config).
      AppUser? localUser;
      for (final candidate in _store.users.values) {
        if (candidate.email.toLowerCase() == normalized) {
          localUser = candidate;
          break;
        }
      }
      if (localUser != null) {
        final storedPassword = _store.passwords[localUser.uid];
        if (storedPassword != null) {
          if (storedPassword != password) {
            throw const AuthException('Incorrect password. Please try again.');
          }
          await _store.setCurrentUser(localUser.uid);
          return localUser;
        }
      }
      // Try Firebase Auth next
      try {
        final credential = await _auth.signInWithEmailAndPassword(
          email: normalized,
          password: password,
        );
        final uid = credential.user?.uid;
        if (uid == null) {
          throw const AuthException('Failed to sign in.');
        }
        // Try to load user profile from Firestore
        try {
          final doc = await _firestore.collection('users').doc(uid).get();
          if (doc.exists && doc.data() != null) {
            final data = doc.data()!;
            final user = AppUser(
              uid: uid,
              name: (data['name'] ?? credential.user?.displayName ?? '') as String,
              email: (data['email'] ?? normalized) as String,
              phone: (data['phone'] ?? '') as String,
              location: (data['location'] ?? '') as String,
              role: (data['role'] ?? 'requester') as String,
              avatar: (data['avatar'] ?? '') as String,
              createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
              updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
            );
            _store.users[uid] = user;
            if (user.isVolunteer) {
              try {
                final vDoc = await _firestore.collection('volunteers').doc(uid).get();
                if (vDoc.exists && vDoc.data() != null) {
                  final vData = vDoc.data()!;
                  final profile = VolunteerProfile(
                    volunteerId: uid,
                    name: (vData['name'] ?? user.name) as String,
                    email: (vData['email'] ?? user.email) as String,
                    phone: (vData['phone'] ?? user.phone) as String,
                    location: (vData['location'] ?? user.location) as String,
                    avatar: (vData['avatar'] ?? user.avatar) as String,
                    skills: List<String>.from(vData['skills'] ?? const []),
                    experience: (vData['experience'] ?? '') as String,
                    about: (vData['about'] ?? '') as String,
                    languages: List<String>.from(vData['languages'] ?? const []),
                    createdAt: (vData['createdAt'] as Timestamp?)?.toDate() ?? user.createdAt,
                    updatedAt: (vData['updatedAt'] as Timestamp?)?.toDate() ?? user.updatedAt,
                  );
                  _store.volunteerProfiles[uid] = profile;
                }
              } catch (_) {
                // Ignore volunteer profile load errors
              }
            }
            await _store.setCurrentUser(uid);
            return user;
          }
        } catch (_) {
          // Ignore Firestore errors, try to create minimal user from auth
        }
        // If no Firestore profile, create minimal user from Firebase Auth
        final now = DateTime.now();
        final user = AppUser(
          uid: uid,
          name: credential.user?.displayName ?? (normalized.contains('@') ? normalized.split('@')[0] : normalized),
          email: normalized,
          phone: '',
          location: '',
          role: normalized.contains('vol') ? 'volunteer' : 'requester',
          avatar: '',
          createdAt: now,
          updatedAt: now,
        );
        _store.users[uid] = user;
        if (user.isVolunteer) {
          _store.volunteerProfiles.putIfAbsent(
            uid,
            () => VolunteerProfile(
              volunteerId: uid,
              name: user.name,
              email: user.email,
              phone: user.phone,
              location: user.location,
              avatar: user.avatar,
              createdAt: now,
              updatedAt: now,
            ),
          );
        }
        await _store.setCurrentUser(uid);
        return user;
      } on FirebaseAuthException catch (e) {
        // Handle demo accounts fallback
        if ((normalized == 'vol@demo.com' && password == 'demo1234') ||
            (normalized == 'user@demo.com' && password == 'demo1234')) {
          // Try to use local demo accounts if they exist
          final matching = _store.users.values
              .where((u) => u.email.toLowerCase() == normalized)
              .toList();
          if (matching.isNotEmpty) {
            final user = matching.first;
            await _store.setCurrentUser(user.uid);
            return user;
          }
        }
        if (e.code == 'user-not-found') {
          throw const AuthException('Account not found. Please register first.');
        }
        if (e.code == 'wrong-password') {
          throw const AuthException('Incorrect password. Please try again.');
        }
        if (e.code == 'invalid-email') {
          throw const AuthException('Invalid email address.');
        }
        if (e.code == 'invalid-credential') {
          throw const AuthException('Invalid email or password.');
        }
        if (e.code == 'user-disabled') {
          throw const AuthException('This account has been disabled.');
        }
        if (e.code == 'too-many-requests') {
          throw const AuthException('Too many attempts. Please try again later.');
        }
        if (e.code == 'network-request-failed') {
          throw const AuthException('Network error. Please check your connection.');
        }
        if (e.code == 'operation-not-allowed') {
          throw const AuthException('Email/password sign-in is not enabled.');
        }
        throw AuthException(e.message ?? 'Authentication failed.');
      }
    } catch (e) {
      if (e is AuthException) rethrow;
      throw AuthException('Login failed. Please try again.');
    }
  }

  Future<AppUser> register({
    required String name,
    required String email,
    required String phone,
    required String location,
    required String role,
    required String password,
    String avatar = '',
  }) async {
    final normalized = email.trim().toLowerCase();
    if (normalized.isEmpty) {
      throw const AuthException('Please enter your email address.');
    }
    for (final existing in _store.users.values) {
      if (existing.email.toLowerCase() == normalized) {
        throw const AuthException(
          'An account with this email already exists. Please login.',
        );
      }
    }

    // Try Firebase first. If it is not configured or unavailable (e.g. the
    // placeholder options in firebase_options.dart or desktop platforms),
    // fall back to a local account so registration still works offline.
    String? uid;
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: normalized,
        password: password,
      );
      uid = credential.user?.uid;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') {
        throw const AuthException(
          'An account with this email already exists. Please login.',
        );
      }
      if (e.code == 'weak-password') {
        throw const AuthException('Password is too weak.');
      }
      if (e.code == 'invalid-email') {
        throw const AuthException('Invalid email address.');
      }
      // Any other Firebase error (invalid API key, provider disabled, network,
      // unsupported platform) falls through to a local account.
    } catch (_) {
      // Firebase unavailable on this platform; use a local account.
    }

    final isFirebaseAccount = uid != null;
    uid ??= _store.newId();
    final now = DateTime.now();
    final user = AppUser(
      uid: uid,
      name: name.trim(),
      email: normalized,
      phone: phone.trim(),
      location: location.trim(),
      role: role,
      avatar: avatar,
      createdAt: now,
      updatedAt: now,
    );

    if (role == 'volunteer') {
      final profile = VolunteerProfile(
        volunteerId: uid,
        name: user.name,
        email: user.email,
        phone: user.phone,
        location: user.location,
        avatar: user.avatar,
        createdAt: now,
        updatedAt: now,
      );
      if (isFirebaseAccount) {
        try {
          await _firestore.collection('volunteers').doc(uid).set({
            'name': profile.name,
            'email': profile.email,
            'phone': profile.phone,
            'location': profile.location,
            'avatar': profile.avatar,
            'skills': profile.skills,
            'experience': profile.experience,
            'about': profile.about,
            'languages': profile.languages,
            'createdAt': Timestamp.fromDate(profile.createdAt),
            'updatedAt': Timestamp.fromDate(profile.updatedAt),
          });
        } catch (_) {
          // Ignore Firestore write errors
        }
      }
      _store.volunteerProfiles[uid] = profile;
    }

    if (isFirebaseAccount) {
      try {
        await _firestore.collection('users').doc(uid).set({
          'name': user.name,
          'email': user.email,
          'phone': user.phone,
          'location': user.location,
          'role': user.role,
          'avatar': user.avatar,
          'createdAt': Timestamp.fromDate(now),
          'updatedAt': Timestamp.fromDate(now),
        });
      } catch (_) {
        // Ignore Firestore write errors
      }
    }

    _store.users[uid] = user;
    _store.passwords[uid] = password;
    await _store.setCurrentUser(uid);
    return user;
  }

  Future<void> logout() async {
    await _auth.signOut();
    await _store.setCurrentUser(null);
  }

  Future<void> changePassword({
    required String uid,
    required String currentPassword,
    required String newPassword,
  }) async {
    final localPassword = _store.passwords[uid];
    if (localPassword != null) {
      if (localPassword != currentPassword) {
        throw const AuthException('Current password is incorrect.');
      }
      _store.passwords[uid] = newPassword;
      _store.refresh();
      return;
    }
    try {
      final user = _auth.currentUser;
      if (user == null || user.email == null) {
        throw const AuthException('Not authenticated.');
      }
      final cred = EmailAuthProvider.credential(
        email: user.email!,
        password: currentPassword,
      );
      await user.reauthenticateWithCredential(cred);
      await user.updatePassword(newPassword);
      _store.refresh();
    } on FirebaseAuthException catch (e) {
      if (e.code == 'wrong-password') {
        throw const AuthException('Current password is incorrect.');
      }
      throw AuthException(e.message ?? 'Failed to change password.');
    } catch (e) {
      if (e is AuthException) rethrow;
      throw AuthException(e.toString());
    }
  }
}