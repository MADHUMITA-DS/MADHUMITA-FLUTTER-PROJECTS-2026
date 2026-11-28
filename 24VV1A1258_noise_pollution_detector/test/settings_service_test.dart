import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:noise_pollution_detector/services/settings_service.dart';

void main() {
  group('SettingsService.defaultApiBaseUrl', () {
    test('uses the Android emulator host on Android', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);

      expect(
        SettingsService.defaultApiBaseUrl,
        const String.fromEnvironment('API_BASE_URL').isNotEmpty
            ? SettingsService.normalizeBaseUrl(
                const String.fromEnvironment('API_BASE_URL'),
              )
            : 'http://10.0.2.2:3000/api',
      );
    });

    test('uses loopback for desktop', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);

      expect(
        SettingsService.defaultApiBaseUrl,
        const String.fromEnvironment('API_BASE_URL').isNotEmpty
            ? SettingsService.normalizeBaseUrl(
                const String.fromEnvironment('API_BASE_URL'),
              )
            : 'http://127.0.0.1:3000/api',
      );
    });
  });

  group('SettingsService.normalizeBaseUrl', () {
    test('adds http and /api when missing', () {
      expect(
        SettingsService.normalizeBaseUrl('192.168.31.21:3000'),
        'http://192.168.31.21:3000/api',
      );
    });

    test('removes duplicate trailing slashes and keeps https', () {
      expect(
        SettingsService.normalizeBaseUrl('https://noise.example.com/api///'),
        'https://noise.example.com/api',
      );
    });

    test('keeps an explicit /api suffix', () {
      expect(
        SettingsService.normalizeBaseUrl('http://10.0.2.2:3000/api'),
        'http://10.0.2.2:3000/api',
      );
    });

    test('falls back to default for empty input', () {
      expect(
        SettingsService.normalizeBaseUrl('   '),
        SettingsService.defaultApiBaseUrl,
      );
    });
  });

  test('migrates the previous hard-coded API default', () async {
    SharedPreferences.setMockInitialValues({
      'api_base_url': 'http://192.168.31.21:3000/api',
    });
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    await SettingsService.instance.init();

    expect(SettingsService.instance.apiBaseUrl, 'http://127.0.0.1:3000/api');
  });
}
