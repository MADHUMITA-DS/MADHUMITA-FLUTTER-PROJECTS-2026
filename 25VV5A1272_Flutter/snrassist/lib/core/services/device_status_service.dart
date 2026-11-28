import 'package:battery_plus/battery_plus.dart';
import 'package:geolocator/geolocator.dart';

import '../../models/geo_coordinate.dart';

/// Wraps battery + location hardware so the UI never crashes when a sensor
/// is missing or permission is refused. Every call degrades gracefully.
class DeviceStatusService {
  const DeviceStatusService();

  /// Battery percentage 0-100, or a neutral default when unavailable.
  Future<int> batteryLevel() async {
    try {
      return await Battery().batteryLevel;
    } catch (_) {
      return 85;
    }
  }

  /// Best-effort current coordinates, or null when unavailable/denied.
  Future<GeoCoordinate?> currentLocation() async {
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return null;
      }

      final last = await Geolocator.getLastKnownPosition();
      if (last != null) {
        return GeoCoordinate(
          latitude: last.latitude,
          longitude: last.longitude,
        );
      }
      final current = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      return GeoCoordinate(
        latitude: current.latitude,
        longitude: current.longitude,
      );
    } catch (_) {
      return null;
    }
  }
}