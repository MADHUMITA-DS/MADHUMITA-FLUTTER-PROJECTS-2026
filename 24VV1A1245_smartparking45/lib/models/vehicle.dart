enum VehicleType { car, bike, ev, van }

class Vehicle {
  final String id;
  final String userId;
  final VehicleType type;
  final String make;
  final String model;
  final String plateNumber;
  final String? color;

  const Vehicle({
    required this.id,
    required this.userId,
    required this.type,
    required this.make,
    required this.model,
    required this.plateNumber,
    this.color,
  });

  String get displayName => '$make $model';

  String get typeLabel {
    switch (type) {
      case VehicleType.car:
        return 'Car';
      case VehicleType.bike:
        return 'Bike';
      case VehicleType.ev:
        return 'Electric Vehicle';
      case VehicleType.van:
        return 'Van';
    }
  }
}
