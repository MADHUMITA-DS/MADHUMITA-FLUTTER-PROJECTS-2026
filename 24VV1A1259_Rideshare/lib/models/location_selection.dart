class LocationSelection {
  final String address;
  final double latitude;
  final double longitude;

  const LocationSelection({
    required this.address,
    required this.latitude,
    required this.longitude,
  });

  factory LocationSelection.fromMap(Map<String, Object?> map, String prefix) {
    return LocationSelection(
      address: map['${prefix}_address'] as String,
      latitude: (map['${prefix}_latitude'] as num).toDouble(),
      longitude: (map['${prefix}_longitude'] as num).toDouble(),
    );
  }

  Map<String, Object?> toMap(String prefix) => {
    '${prefix}_address': address,
    '${prefix}_latitude': latitude,
    '${prefix}_longitude': longitude,
  };
}

class RideSearchLocations {
  final LocationSelection? pickup;
  final LocationSelection? dropoff;

  const RideSearchLocations({this.pickup, this.dropoff});

  RideSearchLocations confirmPickup(LocationSelection? selection) =>
      selection == null
      ? this
      : RideSearchLocations(pickup: selection, dropoff: dropoff);

  RideSearchLocations confirmDropoff(LocationSelection? selection) =>
      selection == null
      ? this
      : RideSearchLocations(pickup: pickup, dropoff: selection);

  Map<String, Object?> toMap() => {
    'id': 1,
    'pickup_address': pickup?.address,
    'pickup_latitude': pickup?.latitude,
    'pickup_longitude': pickup?.longitude,
    'dropoff_address': dropoff?.address,
    'dropoff_latitude': dropoff?.latitude,
    'dropoff_longitude': dropoff?.longitude,
  };

  factory RideSearchLocations.fromMap(Map<String, Object?> map) {
    final pickupAddress = map['pickup_address'] as String?;
    final dropoffAddress = map['dropoff_address'] as String?;
    return RideSearchLocations(
      pickup: pickupAddress == null
          ? null
          : LocationSelection.fromMap(map, 'pickup'),
      dropoff: dropoffAddress == null
          ? null
          : LocationSelection.fromMap(map, 'dropoff'),
    );
  }
}
