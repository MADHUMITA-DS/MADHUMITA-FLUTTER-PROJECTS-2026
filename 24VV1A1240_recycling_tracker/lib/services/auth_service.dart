import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/user.dart';

/// Very small helper that remembers accounts created on the sign up screen
/// using `shared_preferences`.
///
/// This is **not** a database - it only stores a few strings on the device so
/// that a demo account keeps working after the app is closed and opened again.
class AuthService {
  AuthService._();

  static const String _accountsKey = 'registered_accounts';

  /// Adds (or updates) one account in the device storage.
  static Future<void> saveAccount(User user) async {
    final accounts = loadSavedAccounts();
    accounts.removeWhere((a) => a.id == user.id);
    accounts.add(user);
    _write(accounts);
  }

  /// Returns all accounts that were created through the sign up screen.
  static List<User> loadSavedAccounts() {
    final raw = _prefs?.getString(_accountsKey);
    if (raw == null) return [];
    try {
      final decoded = json.decode(raw) as List<dynamic>;
      return decoded
          .map((item) => _userFromJson(Map<String, dynamic>.from(item as Map)))
          .toList();
    } catch (_) {
      // If the stored data is broken we simply start with the sample data.
      return [];
    }
  }

  static SharedPreferences? _prefs;

  /// Loads the device storage once at app start.
  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  static void _write(List<User> accounts) {
    _prefs?.setString(
      _accountsKey,
      json.encode(accounts.map(_userToJson).toList()),
    );
  }

  static Map<String, dynamic> _userToJson(User user) {
    return {
      'id': user.id,
      'fullName': user.fullName,
      'email': user.email,
      'phone': user.phone,
      'address': user.address,
      'area': user.area,
      'password': user.password,
      'role': user.role.name,
      'points': user.points,
      'totalWasteKg': user.totalWasteKg,
      'pickupCount': user.pickupCount,
    };
  }

  static User _userFromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] as String? ?? 'u',
      fullName: json['fullName'] as String? ?? 'User',
      email: json['email'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      address: json['address'] as String? ?? '',
      area: json['area'] as String? ?? '',
      password: json['password'] as String? ?? '123456',
      role: json['role'] == UserRole.admin.name
          ? UserRole.admin
          : UserRole.user,
      points: (json['points'] as num?)?.toInt() ?? 0,
      totalWasteKg: (json['totalWasteKg'] as num?)?.toDouble() ?? 0,
      pickupCount: (json['pickupCount'] as num?)?.toInt() ?? 0,
    );
  }
}
