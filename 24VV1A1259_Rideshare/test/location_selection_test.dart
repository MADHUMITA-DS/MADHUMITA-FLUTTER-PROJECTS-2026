import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:portfolio/models/location_selection.dart';
import 'package:portfolio/services/nominatim_service.dart';
import 'package:portfolio/widgets/location_picker.dart';

void main() {
  const pickup = LocationSelection(
    address: 'Pickup, Sample City',
    latitude: 12.34,
    longitude: 56.78,
  );
  const dropoff = LocationSelection(
    address: 'Drop-off, Sample City',
    latitude: 12.45,
    longitude: 56.89,
  );

  test('confirming pickup leaves drop-off untouched', () {
    const initial = RideSearchLocations(dropoff: dropoff);
    final updated = initial.confirmPickup(pickup);

    expect(updated.pickup, pickup);
    expect(updated.dropoff, dropoff);
  });

  test('confirming drop-off leaves pickup untouched', () {
    const initial = RideSearchLocations(pickup: pickup);
    final updated = initial.confirmDropoff(dropoff);

    expect(updated.pickup, pickup);
    expect(updated.dropoff, dropoff);
  });

  test('cancelling picker does not alter either selection', () {
    const initial = RideSearchLocations(pickup: pickup, dropoff: dropoff);

    expect(initial.confirmPickup(null), same(initial));
    expect(initial.confirmDropoff(null), same(initial));
  });

  test(
    'search selections retain the confirmed coordinates when serialized',
    () {
      const initial = RideSearchLocations(pickup: pickup, dropoff: dropoff);
      final restored = RideSearchLocations.fromMap(initial.toMap());

      expect(restored.pickup?.latitude, pickup.latitude);
      expect(restored.pickup?.longitude, pickup.longitude);
      expect(restored.dropoff?.latitude, dropoff.latitude);
      expect(restored.dropoff?.longitude, dropoff.longitude);
    },
  );

  test('location failures are mapped to specific user guidance', () {
    expect(
      locationErrorMessage(
        const PermissionDeniedException('Permission denied'),
      ),
      contains('Permission denied'),
    );
    expect(
      locationErrorMessage(const LocationServiceDisabledException()),
      contains('Location services are off'),
    );
    expect(
      locationErrorMessage(TimeoutException('Timed out')),
      contains('could not be found in time'),
    );
    expect(
      nominatimErrorMessage(
        const NominatimRequestException('Rate limit reached'),
      ),
      contains('Rate limit reached'),
    );
  });
}
