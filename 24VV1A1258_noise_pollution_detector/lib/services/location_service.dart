import 'package:geolocator/geolocator.dart';

import 'permission_service.dart';

class LocationService {
  static final LocationService instance = LocationService._internal();

  LocationService._internal();

  Future<Position?> getCurrentPosition() async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) return null;

      final granted = await PermissionService.instance.requestLocation();
      if (!granted) return null;

      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 10),
        ),
      );
    } catch (_) {
      return null;
    }
  }

  Future<String?> getLastKnownLabel() async {
    final position = await getCurrentPosition();
    if (position == null) return null;
    return formatLabel(position.latitude, position.longitude);
  }

  static String formatLabel(double latitude, double longitude) {
    return '${latitude.toStringAsFixed(5)}, ${longitude.toStringAsFixed(5)}';
  }
}
