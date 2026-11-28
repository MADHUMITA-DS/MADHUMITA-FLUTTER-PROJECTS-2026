import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Check whether a user is currently logged in
  static bool isLoggedIn() {
    return _auth.currentUser != null;
  }

  // Get the currently logged-in user
  static User? get currentUser {
    return _auth.currentUser;
  }

static Future<Map<String, dynamic>?> getUserProfile() async {
  final user = _auth.currentUser;

  if (user == null) {
    return null;
  }

  final doc = await _firestore
      .collection('users')
      .doc(user.uid)
      .get();

  if (!doc.exists) {
    return null;
  }

  return doc.data();
}

static Future<void> addDonation({
  required String category,
  required int quantity,
  required String condition,
  required String description,
  required String deliveryMethod,
}) async {
  final user = _auth.currentUser;

  if (user == null) {
    throw Exception('User is not logged in.');
  }

  await _firestore.collection('donations').add({
    'userId': user.uid,
    'category': category,
    'quantity': quantity,
    'condition': condition,
    'description': description.trim(),
    'deliveryMethod': deliveryMethod,
    'status': 'Pending',
    'createdAt': FieldValue.serverTimestamp(),
  });
}
static Future<void> addRequest({
  required String category,
  required int quantity,
  required String reason,
  required String location,
}) async {
  final user = _auth.currentUser;

  if (user == null) {
    throw Exception('User is not logged in.');
  }

  await _firestore.collection('requests').add({
    'userId': user.uid,
    'category': category,
    'quantity': quantity,
    'reason': reason.trim(),
    'location': location.trim(),
    'status': 'Pending',
    'createdAt': FieldValue.serverTimestamp(),
  });
}
  // Create a new account
  static Future<UserCredential> signup({
    required String name,
    required String email,
    required String password,
    required String phone,
    required String role,
  }) async {
    // Create Firebase Authentication account
    print('BEFORE AUTH CREATE');

    final userCredential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    print('AFTER AUTH CREATE');

    final user = userCredential.user;

    if (user == null) {
      throw Exception('User account could not be created.');
    }

    // Save additional user information in Firestore
    print('BEFORE FIRESTORE SAVE');

    await _firestore.collection('users').doc(user.uid).set({
      'uid': user.uid,
      'name': name.trim(),
      'email': email.trim(),
      'phone': phone.trim(),
      'role': role,
      'createdAt': FieldValue.serverTimestamp(),
    });

    print('AFTER FIRESTORE SAVE');

    return userCredential;
  }

  // Login existing user
  static Future<UserCredential> login({
    required String email,
    required String password,
  }) async {
    return await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  // Logout
  static Future<void> logout() async {
    await _auth.signOut();
  }

    // Delete current account
  static Future<void> deleteAccount() async {
    final user = _auth.currentUser;

    if (user == null) {
      return;
    }

    // Delete all donations created by this user
    final donations = await _firestore
        .collection('donations')
        .where('userId', isEqualTo: user.uid)
        .get();

    for (final donation in donations.docs) {
      await donation.reference.delete();
    }

    // Delete user profile
    await _firestore
        .collection('users')
        .doc(user.uid)
        .delete();

    // Delete Firebase Authentication account
    await user.delete();
  }
}