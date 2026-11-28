import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/noise_measurement.dart';
import 'session_service.dart';
import 'settings_service.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  const ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class ApiService {
  static const Duration timeoutDuration = Duration(seconds: 10);

  static String get baseUrl => SettingsService.instance.apiBaseUrl;

  static Future<Map<String, String>> _headers() async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    final token = await SessionService.getToken();
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  static Future<bool> checkHealth() async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/health'))
          .timeout(timeoutDuration);
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  static Future<List<NoiseMeasurement>> getMeasurements({
    int limit = 1000,
  }) async {
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/measurements?limit=$limit'),
            headers: await _headers(),
          )
          .timeout(timeoutDuration);

      if (response.statusCode != 200) {
        throw ApiException(
          _messageFrom(response),
          statusCode: response.statusCode,
        );
      }

      final decoded = jsonDecode(response.body);
      final List<dynamic> data = decoded is List
          ? decoded
          : decoded is Map<String, dynamic>
          ? (decoded['measurements'] as List<dynamic>? ?? const [])
          : const [];

      return data
          .whereType<Map<String, dynamic>>()
          .map(NoiseMeasurement.fromApiMap)
          .toList();
    } on http.ClientException {
      throw const ApiException(
        'Unable to reach the server. Check the API address and Wi-Fi connection.',
      );
    } on TimeoutException {
      throw const ApiException('Server request timed out. Please try again.');
    } on http.ClientException {
      throw const ApiException('Network error while contacting the server.');
    } on FormatException {
      throw const ApiException('The server returned an invalid response.');
    }
  }

  static Future<int> createMeasurement(NoiseMeasurement measurement) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/measurements'),
            headers: await _headers(),
            body: jsonEncode(measurement.toApiMap()),
          )
          .timeout(timeoutDuration);

      final data = _decode(response);
      final id = data['id'];

      if (response.statusCode != 201 && response.statusCode != 200) {
        throw ApiException(
          _messageFrom(response, data),
          statusCode: response.statusCode,
        );
      }

      if (id is int) return id;
      final parsed = int.tryParse(id?.toString() ?? '');
      if (parsed == null) {
        throw const ApiException('Server did not return a measurement id.');
      }
      return parsed;
    } on http.ClientException {
      throw const ApiException('Offline: measurement could not be synced.');
    } on TimeoutException {
      throw const ApiException('Sync timed out. Measurement remains queued.');
    } on http.ClientException {
      throw const ApiException('Network error during sync.');
    }
  }

  static Future<void> updateMeasurement(NoiseMeasurement measurement) async {
    final remoteId = measurement.remoteId;
    if (remoteId == null) {
      throw const ApiException('This measurement has not been synced yet.');
    }

    try {
      final response = await http
          .put(
            Uri.parse('$baseUrl/measurements/$remoteId'),
            headers: await _headers(),
            body: jsonEncode({
              'decibel': double.parse(measurement.decibel.toStringAsFixed(2)),
              'noise_level': measurement.noiseLevel,
              'timestamp': measurement.toApiMap()['timestamp'],
              'duration': measurement.duration ?? 5,
              if (measurement.latitude != null)
                'latitude': measurement.latitude,
              if (measurement.longitude != null)
                'longitude': measurement.longitude,
              'location_name': measurement.locationName,
            }),
          )
          .timeout(timeoutDuration);

      if (response.statusCode != 200) {
        throw ApiException(
          _messageFrom(response),
          statusCode: response.statusCode,
        );
      }
    } on http.ClientException {
      throw const ApiException('Unable to reach the server for update.');
    } on TimeoutException {
      throw const ApiException('Update request timed out.');
    }
  }

  static Future<void> deleteMeasurement(int remoteId) async {
    try {
      final response = await http
          .delete(
            Uri.parse('$baseUrl/measurements/$remoteId'),
            headers: await _headers(),
          )
          .timeout(timeoutDuration);

      if (response.statusCode != 200 && response.statusCode != 404) {
        throw ApiException(
          _messageFrom(response),
          statusCode: response.statusCode,
        );
      }
    } on http.ClientException {
      throw const ApiException('Unable to reach the server for deletion.');
    } on TimeoutException {
      throw const ApiException('Delete request timed out.');
    }
  }

  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    return _authRequest(
      path: '/auth/login',
      body: {'email': email, 'password': password},
      successCode: 200,
    );
  }

  static Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
  }) async {
    return _authRequest(
      path: '/auth/register',
      body: {'name': name, 'email': email, 'password': password},
      successCode: 201,
    );
  }

  static Future<Map<String, dynamic>> _authRequest({
    required String path,
    required Map<String, dynamic> body,
    required int successCode,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl$path'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(timeoutDuration);

      final data = _decode(response);

      if (response.statusCode == successCode) {
        return {
          'success': true,
          'message': data['message'] ?? 'Success',
          'token': data['token'],
          'user': data['user'],
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Request failed (${response.statusCode})',
      };
    } on http.ClientException {
      return {
        'success': false,
        'message':
            'Unable to connect to NoiseGuard server. Make sure the backend is running.',
      };
    } on TimeoutException {
      return {
        'success': false,
        'message': 'Server connection timed out. Check the API address.',
      };
    } catch (error) {
      return {
        'success': false,
        'message': error.toString().replaceFirst('ApiException: ', ''),
      };
    }
  }

  static Map<String, dynamic> _decode(http.Response response) {
    if (response.body.trim().isEmpty) return {};
    try {
      final decoded = jsonDecode(response.body);
      return decoded is Map<String, dynamic> ? decoded : {};
    } catch (_) {
      return {};
    }
  }

  static String _messageFrom(
    http.Response response, [
    Map<String, dynamic>? data,
  ]) {
    final body = data ?? _decode(response);
    final message = body['message']?.toString();
    if (message != null && message.isNotEmpty) return message;
    return 'Server returned status ${response.statusCode}.';
  }
}
