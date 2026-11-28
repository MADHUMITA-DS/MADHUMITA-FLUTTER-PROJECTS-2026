import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../models/location_selection.dart';

class NominatimService {
  NominatimService._();

  static const _minimumRequestInterval = Duration(seconds: 1);
  static const _requestTimeout = Duration(seconds: 15);
  static const _maxCachedResults = 256;
  static final http.Client _client = http.Client();
  static Future<void> _requestQueue = Future<void>.value();
  static DateTime? _lastRequestStartedAt;
  static final Map<String, LocationSelection?> _searchCache = {};
  static final Map<String, String?> _reverseCache = {};

  static Future<LocationSelection?> search(String query) async {
    final normalizedQuery = query.trim();
    if (normalizedQuery.isEmpty) return null;
    final cacheKey = normalizedQuery.toLowerCase();
    if (_searchCache.containsKey(cacheKey)) return _searchCache[cacheKey];

    final response = await _get(
      Uri.https('nominatim.openstreetmap.org', '/search', {
        'q': normalizedQuery,
        'format': 'jsonv2',
        'limit': '1',
        'addressdetails': '1',
      }),
    );
    final results = jsonDecode(response.body);
    if (results is! List || results.isEmpty) {
      _remember(_searchCache, cacheKey, null);
      return null;
    }
    final first = results.first;
    if (first is! Map<String, dynamic>) {
      throw const FormatException('Unexpected address search response.');
    }

    final latitude = double.tryParse(first['lat']?.toString() ?? '');
    final longitude = double.tryParse(first['lon']?.toString() ?? '');
    final address = first['display_name']?.toString().trim();
    if (latitude == null ||
        longitude == null ||
        address == null ||
        address.isEmpty) {
      throw const FormatException('Address search returned incomplete data.');
    }
    final selection = LocationSelection(
      address: address,
      latitude: latitude,
      longitude: longitude,
    );
    _remember(_searchCache, cacheKey, selection);
    return selection;
  }

  static Future<String?> reverseGeocode(LatLng point) async {
    final cacheKey =
        '${point.latitude.toStringAsFixed(5)},'
        '${point.longitude.toStringAsFixed(5)}';
    if (_reverseCache.containsKey(cacheKey)) return _reverseCache[cacheKey];

    final response = await _get(
      Uri.https('nominatim.openstreetmap.org', '/reverse', {
        'lat': point.latitude.toString(),
        'lon': point.longitude.toString(),
        'format': 'jsonv2',
        'zoom': '18',
        'addressdetails': '1',
      }),
    );
    final result = jsonDecode(response.body);
    if (result is! Map<String, dynamic>) {
      throw const FormatException('Unexpected reverse-geocoding response.');
    }
    final address = result['display_name']?.toString().trim();
    final resolvedAddress = address == null || address.isEmpty ? null : address;
    _remember(_reverseCache, cacheKey, resolvedAddress);
    return resolvedAddress;
  }

  static void _remember<T>(Map<String, T> cache, String key, T value) {
    if (cache.length >= _maxCachedResults && !cache.containsKey(key)) {
      cache.remove(cache.keys.first);
    }
    cache[key] = value;
  }

  static Future<http.Response> _get(Uri uri) {
    final completer = Completer<http.Response>();
    _requestQueue = _requestQueue.then((_) async {
      final lastRequest = _lastRequestStartedAt;
      if (lastRequest != null) {
        final remaining =
            _minimumRequestInterval - DateTime.now().difference(lastRequest);
        if (remaining > Duration.zero) await Future<void>.delayed(remaining);
      }

      _lastRequestStartedAt = DateTime.now();
      try {
        final headers = <String, String>{'Accept-Language': 'en'};
        if (!kIsWeb) {
          headers['User-Agent'] = 'RideShareDemo/1.0 (location-picker)';
        }
        final response = await _client
            .get(uri, headers: headers)
            .timeout(_requestTimeout);
        if (response.statusCode == 429 || response.statusCode == 403) {
          throw const NominatimRequestException(
            'Address lookup is temporarily limited by the free geocoding service. '
            'Wait a moment or select a point directly on the map.',
          );
        }
        if (response.statusCode != 200) {
          throw NominatimRequestException(
            'Address lookup failed (HTTP ${response.statusCode}). '
            'You can still confirm the selected coordinates.',
          );
        }
        completer.complete(response);
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }
}

class NominatimRequestException implements Exception {
  final String message;

  const NominatimRequestException(this.message);

  @override
  String toString() => message;
}

String nominatimErrorMessage(Object error) {
  if (error is NominatimRequestException) return error.message;
  if (error is TimeoutException) {
    return 'Address lookup timed out. Check your connection or confirm coordinates without an address.';
  }
  if (error is http.ClientException) {
    return 'Address lookup could not connect. Check your internet connection.';
  }
  if (error is FormatException) {
    return 'The address service returned an unexpected response. Try again.';
  }
  return 'Address lookup failed: $error';
}
