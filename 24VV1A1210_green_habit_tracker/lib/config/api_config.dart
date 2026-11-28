import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Centralized configuration for the Green Habit Tracker REST API.
class ApiConfig {
  static const String _customUrlKey = 'custom_api_base_url';

  // Cached URL once loaded
  static String? _cachedBaseUrl;

  /// Default port where Spring Boot runs
  static const int defaultPort = 8080;

  /// Determines default base URL based on the current platform:
  /// - Web / Windows / macOS / Linux: http://localhost:8080/api
  /// - Android Emulator: http://10.0.2.2:8080/api (10.0.2.2 maps to host machine)
  /// - iOS Simulator: http://localhost:8080/api
  static String get defaultBaseUrl {
    if (kIsWeb) {
      return 'http://localhost:$defaultPort/api';
    }
    try {
      if (Platform.isAndroid) {
        return 'http://10.0.2.2:$defaultPort/api';
      } else if (Platform.isIOS || Platform.isMacOS || Platform.isWindows || Platform.isLinux) {
        return 'http://localhost:$defaultPort/api';
      }
    } catch (_) {}
    return 'http://localhost:$defaultPort/api';
  }

  /// Returns the active API base URL.
  /// Checks memory cache first, then default.
  static String get baseUrl {
    return _cachedBaseUrl ?? defaultBaseUrl;
  }

  /// Loads custom base URL from SharedPreferences if configured by the user.
  static Future<String> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_customUrlKey);
      if (saved != null && saved.trim().isNotEmpty) {
        _cachedBaseUrl = saved.trim();
        return _cachedBaseUrl!;
      }
    } catch (_) {}
    _cachedBaseUrl = defaultBaseUrl;
    return _cachedBaseUrl!;
  }

  /// Allows setting a custom base URL (e.g. `http://192.168.1.50:8080/api` for physical phone testing).
  static Future<void> setBaseUrl(String url) async {
    _cachedBaseUrl = url.trim();
    try {
      final prefs = await SharedPreferences.getInstance();
      if (url.trim().isEmpty || url.trim() == defaultBaseUrl) {
        await prefs.remove(_customUrlKey);
      } else {
        await prefs.setString(_customUrlKey, url.trim());
      }
    } catch (_) {}
  }

  /// Resets to platform default base URL.
  static Future<void> resetToDefault() async {
    _cachedBaseUrl = defaultBaseUrl;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_customUrlKey);
    } catch (_) {}
  }
}
