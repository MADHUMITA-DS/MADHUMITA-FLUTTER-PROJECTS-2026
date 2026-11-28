import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models.dart';

/// Clean REST API Client for Green Habit Tracker backend.
class ApiService {
  static const Duration timeoutDuration = Duration(seconds: 7);

  static Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  /// Health check to verify if Spring Boot + MySQL backend is online.
  static Future<bool> isBackendReachable() async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/health');
      final res = await http.get(uri).timeout(const Duration(seconds: 3));
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  // ============================================================
  // AUTHENTICATION
  // ============================================================

  static Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
    required String avatarEmoji,
  }) async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/auth/register');
      final body = jsonEncode({
        'name': name,
        'email': email,
        'password': password,
        'avatarEmoji': avatarEmoji,
      });

      final response = await http.post(uri, headers: _headers, body: body).timeout(timeoutDuration);
      if (response.body.trim().isEmpty) {
        return {'success': false, 'message': 'Empty response from server'};
      }
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return data;
    } on TimeoutException {
      debugPrint('[API] Register timeout');
      return {'success': false, 'message': 'Connection timed out. Is the backend server running?'};
    } catch (e) {
      debugPrint('[API] Register error: $e');
      return {'success': false, 'message': 'Cannot reach backend server. Please check connection.'};
    }
  }

  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/auth/login');
      final body = jsonEncode({
        'email': email,
        'password': password,
      });

      final response = await http.post(uri, headers: _headers, body: body).timeout(timeoutDuration);
      if (response.body.trim().isEmpty) {
        return {'success': false, 'message': 'Empty response from server'};
      }
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return data;
    } on TimeoutException {
      debugPrint('[API] Login timeout');
      return {'success': false, 'message': 'Connection timed out. Please check backend server.'};
    } catch (e) {
      debugPrint('[API] Login error: $e');
      return {'success': false, 'message': 'Unable to connect to backend server ($e)'};
    }
  }

  static Future<Map<String, dynamic>> demoLogin() async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/auth/demo');
      final response = await http.post(uri, headers: _headers).timeout(timeoutDuration);
      if (response.body.trim().isEmpty) {
        return {'success': false, 'message': 'Empty response from server'};
      }
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return data;
    } catch (e) {
      debugPrint('[API] Demo login error: $e');
      return {'success': false, 'message': 'Could not sign in with demo account.'};
    }
  }

  // ============================================================
  // USER PROFILE & SETTINGS
  // ============================================================

  static Future<UserProfile?> getUserProfile(String userIdOrEmail) async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/users/$userIdOrEmail/profile');
      final response = await http.get(uri, headers: _headers).timeout(timeoutDuration);
      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        return UserProfile.fromJson(json);
      }
    } catch (e) {
      debugPrint('[API] getUserProfile error: $e');
    }
    return null;
  }

  static Future<UserProfile?> updateUserProfile(String userIdOrEmail, UserProfile profile) async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/users/$userIdOrEmail/profile');
      final response = await http.put(
        uri,
        headers: _headers,
        body: jsonEncode(profile.toJson()),
      ).timeout(timeoutDuration);
      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        return UserProfile.fromJson(json);
      }
    } catch (e) {
      debugPrint('[API] updateUserProfile error: $e');
    }
    return null;
  }

  static Future<void> updateUserXP(String userIdOrEmail, int xpGain) async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/users/$userIdOrEmail/xp');
      await http.post(
        uri,
        headers: _headers,
        body: jsonEncode({'xp': xpGain}),
      ).timeout(timeoutDuration);
    } catch (e) {
      debugPrint('[API] updateUserXP error: $e');
    }
  }

  static Future<AppSettings?> getSettings(String userIdOrEmail) async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/users/$userIdOrEmail/settings');
      final response = await http.get(uri, headers: _headers).timeout(timeoutDuration);
      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        return AppSettings.fromJson(json);
      }
    } catch (e) {
      debugPrint('[API] getSettings error: $e');
    }
    return null;
  }

  static Future<AppSettings?> saveSettings(String userIdOrEmail, AppSettings settings) async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/users/$userIdOrEmail/settings');
      final response = await http.put(
        uri,
        headers: _headers,
        body: jsonEncode(settings.toJson()),
      ).timeout(timeoutDuration);
      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        return AppSettings.fromJson(json);
      }
    } catch (e) {
      debugPrint('[API] saveSettings error: $e');
    }
    return null;
  }

  // ============================================================
  // HABITS
  // ============================================================

  static Future<List<Habit>> getAllHabits(String userIdOrEmail) async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/users/$userIdOrEmail/habits');
      final response = await http.get(uri, headers: _headers).timeout(timeoutDuration);
      if (response.statusCode == 200) {
        final List<dynamic> list = jsonDecode(response.body);
        return list.map((item) => Habit.fromJson(item as Map<String, dynamic>)).toList();
      }
    } catch (e) {
      debugPrint('[API] getAllHabits error: $e');
    }
    return [];
  }

  static Future<Habit?> addHabit(String userIdOrEmail, Habit habit) async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/users/$userIdOrEmail/habits');
      final response = await http.post(
        uri,
        headers: _headers,
        body: jsonEncode(habit.toJson()),
      ).timeout(timeoutDuration);
      if (response.statusCode == 200) {
        return Habit.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
    } catch (e) {
      debugPrint('[API] addHabit error: $e');
    }
    return null;
  }

  static Future<Habit?> updateHabit(Habit habit) async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/habits/${habit.id}');
      final response = await http.put(
        uri,
        headers: _headers,
        body: jsonEncode(habit.toJson()),
      ).timeout(timeoutDuration);
      if (response.statusCode == 200) {
        return Habit.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
    } catch (e) {
      debugPrint('[API] updateHabit error: $e');
    }
    return null;
  }

  static Future<bool> deleteHabit(String habitId) async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/habits/$habitId');
      final response = await http.delete(uri, headers: _headers).timeout(timeoutDuration);
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('[API] deleteHabit error: $e');
      return false;
    }
  }

  static Future<Habit?> completeHabit(String habitId, {String? date}) async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/habits/$habitId/complete');
      final body = jsonEncode(date != null ? {'date': date} : {});
      final response = await http.post(uri, headers: _headers, body: body).timeout(timeoutDuration);
      if (response.statusCode == 200) {
        return Habit.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
    } catch (e) {
      debugPrint('[API] completeHabit error: $e');
    }
    return null;
  }

  static Future<Habit?> undoCompletion(String habitId, {String? date}) async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/habits/$habitId/undo');
      final body = jsonEncode(date != null ? {'date': date} : {});
      final response = await http.post(uri, headers: _headers, body: body).timeout(timeoutDuration);
      if (response.statusCode == 200) {
        return Habit.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      }
    } catch (e) {
      debugPrint('[API] undoCompletion error: $e');
    }
    return null;
  }

  static Future<void> seedDefaultHabits(String userIdOrEmail) async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/users/$userIdOrEmail/habits/seed-defaults');
      await http.post(uri, headers: _headers).timeout(timeoutDuration);
    } catch (e) {
      debugPrint('[API] seedDefaultHabits error: $e');
    }
  }

  // ============================================================
  // ACHIEVEMENTS
  // ============================================================

  static Future<List<String>> getUnlockedAchievements(String userIdOrEmail) async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/users/$userIdOrEmail/achievements');
      final response = await http.get(uri, headers: _headers).timeout(timeoutDuration);
      if (response.statusCode == 200) {
        final List<dynamic> list = jsonDecode(response.body);
        return list.map((e) => e.toString()).toList();
      }
    } catch (e) {
      debugPrint('[API] getUnlockedAchievements error: $e');
    }
    return [];
  }

  static Future<void> unlockAchievement(String userIdOrEmail, String achievementId) async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/users/$userIdOrEmail/achievements/$achievementId');
      await http.post(uri, headers: _headers).timeout(timeoutDuration);
    } catch (e) {
      debugPrint('[API] unlockAchievement error: $e');
    }
  }

  // ============================================================
  // ECO SESSIONS & ANALYTICS
  // ============================================================

  static Future<List<Map<String, dynamic>>> getEcoSessions(String userIdOrEmail) async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/users/$userIdOrEmail/eco-sessions');
      final response = await http.get(uri, headers: _headers).timeout(timeoutDuration);
      if (response.statusCode == 200) {
        final List<dynamic> list = jsonDecode(response.body);
        return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      }
    } catch (e) {
      debugPrint('[API] getEcoSessions error: $e');
    }
    return [];
  }

  static Future<void> saveEcoSession(String userIdOrEmail, Map<String, dynamic> session) async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/users/$userIdOrEmail/eco-sessions');
      await http.post(
        uri,
        headers: _headers,
        body: jsonEncode(session),
      ).timeout(timeoutDuration);
    } catch (e) {
      debugPrint('[API] saveEcoSession error: $e');
    }
  }

  static Future<List<Map<String, dynamic>>> getDailyRecords(String userIdOrEmail) async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/users/$userIdOrEmail/daily-records');
      final response = await http.get(uri, headers: _headers).timeout(timeoutDuration);
      if (response.statusCode == 200) {
        final List<dynamic> list = jsonDecode(response.body);
        return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      }
    } catch (e) {
      debugPrint('[API] getDailyRecords error: $e');
    }
    return [];
  }

  static Future<void> saveDailyRecord(String userIdOrEmail, Map<String, dynamic> record) async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/users/$userIdOrEmail/daily-records');
      await http.post(
        uri,
        headers: _headers,
        body: jsonEncode(record),
      ).timeout(timeoutDuration);
    } catch (e) {
      debugPrint('[API] saveDailyRecord error: $e');
    }
  }

  static Future<bool?> isQuestCompletedToday(String userIdOrEmail) async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/users/$userIdOrEmail/daily-quest');
      final response = await http.get(uri, headers: _headers).timeout(timeoutDuration);
      if (response.statusCode == 200 && response.body.trim().isNotEmpty) {
        final map = jsonDecode(response.body) as Map<String, dynamic>;
        return map['completed'] == true;
      }
    } catch (e) {
      debugPrint('[API] isQuestCompletedToday error: $e');
    }
    return null;
  }

  static Future<void> markQuestCompletedToday(String userIdOrEmail) async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/users/$userIdOrEmail/daily-quest/complete');
      await http.post(uri, headers: _headers).timeout(timeoutDuration);
    } catch (e) {
      debugPrint('[API] markQuestCompletedToday error: $e');
    }
  }
}
