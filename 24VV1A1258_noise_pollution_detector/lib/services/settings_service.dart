import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsService {
  static String get defaultApiBaseUrl {
    const configuredUrl = String.fromEnvironment('API_BASE_URL');
    if (configuredUrl.isNotEmpty) return normalizeBaseUrl(configuredUrl);

    final host = !kIsWeb && defaultTargetPlatform == TargetPlatform.android
        ? '10.0.2.2'
        : '127.0.0.1';
    return 'http://$host:3000/api';
  }

  static const String _apiKey = 'api_base_url';
  static const String _calibrationKey = 'calibration_offset';
  static const String _autoSaveKey = 'auto_save_enabled';
  static const String _locationKey = 'location_tagging_enabled';
  static const String _legacyDefaultApiBaseUrl =
      'http://192.168.31.21:3000/api';

  static final SettingsService instance = SettingsService._internal();

  SettingsService._internal();

  SharedPreferences? _prefs;

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
    if (normalizeBaseUrl(_prefs!.getString(_apiKey) ?? '') ==
        _legacyDefaultApiBaseUrl) {
      await _prefs!.setString(_apiKey, defaultApiBaseUrl);
    }
  }

  SharedPreferences get _storage {
    final prefs = _prefs;
    if (prefs == null) {
      throw StateError('SettingsService.init() must be called first');
    }
    return prefs;
  }

  String get apiBaseUrl {
    final stored = _storage.getString(_apiKey);
    return normalizeBaseUrl(stored ?? defaultApiBaseUrl);
  }

  Future<void> setApiBaseUrl(String value) async {
    await _storage.setString(_apiKey, normalizeBaseUrl(value));
  }

  double get calibrationOffset => _storage.getDouble(_calibrationKey) ?? 0.0;

  Future<void> setCalibrationOffset(double value) async {
    await _storage.setDouble(_calibrationKey, value.clamp(-30.0, 30.0));
  }

  bool get autoSaveEnabled => _storage.getBool(_autoSaveKey) ?? true;

  Future<void> setAutoSaveEnabled(bool value) async {
    await _storage.setBool(_autoSaveKey, value);
  }

  bool get locationTaggingEnabled => _storage.getBool(_locationKey) ?? false;

  Future<void> setLocationTaggingEnabled(bool value) async {
    await _storage.setBool(_locationKey, value);
  }

  static String normalizeBaseUrl(String value) {
    var url = value.trim();
    if (url.isEmpty) return defaultApiBaseUrl;
    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      url = 'http://$url';
    }
    while (url.endsWith('/')) {
      url = url.substring(0, url.length - 1);
    }
    if (!url.endsWith('/api')) {
      url = '$url/api';
    }
    return url;
  }
}
