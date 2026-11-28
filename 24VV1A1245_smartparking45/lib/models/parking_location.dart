import 'parking_slot.dart';

enum ParkingType { mall, street, mallParking, railway, airport, techPark }

class ParkingLocation {
  final String id;
  final String name;
  final String address;
  final double distanceKm;
  final double pricePerHour;
  final double rating;
  final bool isOpen;
  final ParkingType type;
  final List<String> facilities;
  final String description;
  final String? imageUrl;
  final String openingHours;
  final List<ParkingSlot> slots;

  const ParkingLocation({
    required this.id,
    required this.name,
    required this.address,
    required this.distanceKm,
    required this.pricePerHour,
    required this.rating,
    required this.isOpen,
    required this.type,
    required this.facilities,
    required this.description,
    this.imageUrl,
    required this.openingHours,
    required this.slots,
  });

  String get typeLabel {
    switch (type) {
      case ParkingType.mall:
        return 'Mall';
      case ParkingType.street:
        return 'Street';
      case ParkingType.mallParking:
        return 'Mall';
      case ParkingType.railway:
        return 'Railway';
      case ParkingType.airport:
        return 'Airport';
      case ParkingType.techPark:
        return 'Tech Park';
    }
  }

  int get totalSlots => slots.length;

  int get availableSlots =>
      slots.where((s) => s.status == SlotStatus.available).length;

  int get occupiedSlots =>
      slots.where((s) => s.status == SlotStatus.occupied).length;

  int get reservedSlots =>
      slots.where((s) => s.status == SlotStatus.reserved).length;

  ParkingLocation withSlots(List<ParkingSlot> updatedSlots) {
    return ParkingLocation(
      id: id,
      name: name,
      address: address,
      distanceKm: distanceKm,
      pricePerHour: pricePerHour,
      rating: rating,
      isOpen: isOpen,
      type: type,
      facilities: facilities,
      description: description,
      imageUrl: imageUrl,
      openingHours: openingHours,
      slots: updatedSlots,
    );
  }
}