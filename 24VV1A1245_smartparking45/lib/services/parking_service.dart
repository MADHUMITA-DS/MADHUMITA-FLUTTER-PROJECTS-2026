import '../data/mock_data.dart';
import '../models/parking_location.dart';
import '../models/parking_slot.dart';

class ParkingService {
  final List<ParkingLocation> _locations = List.of(MockData.parkingLocations);

  List<ParkingLocation> get all => List.unmodifiable(_locations);

  ParkingLocation getById(String id) {
    return _locations.firstWhere((l) => l.id == id);
  }

  ParkingLocation? tryGet(String id) {
    for (final location in _locations) {
      if (location.id == id) return location;
    }
    return null;
  }

  List<ParkingLocation> search(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return all;
    return _locations
        .where((l) =>
            l.name.toLowerCase().contains(q) ||
            l.address.toLowerCase().contains(q) ||
            l.typeLabel.toLowerCase().contains(q))
        .toList();
  }

  List<ParkingLocation> get nearby => List.of(all)
    ..sort((a, b) => a.distanceKm.compareTo(b.distanceKm));

  List<ParkingLocation> get cheapest => List.of(all)
    ..sort((a, b) => a.pricePerHour.compareTo(b.pricePerHour));

  List<ParkingLocation> get highestRated => List.of(all)
    ..sort((a, b) => b.rating.compareTo(a.rating));

  List<ParkingLocation> get mostAvailable => List.of(all)
    ..sort((a, b) => b.availableSlots.compareTo(a.availableSlots));

  void reserveSlot(String locationId, String slotId) {
    _updateSlot(locationId, slotId, SlotStatus.reserved);
  }

  void releaseSlot(String locationId, String slotId) {
    _updateSlot(locationId, slotId, SlotStatus.available);
  }

  void _updateSlot(String locationId, String slotId, SlotStatus status) {
    final index = _locations.indexWhere((l) => l.id == locationId);
    if (index == -1) return;
    final location = _locations[index];
    final updatedSlots = location.slots
        .map((s) => s.id == slotId ? s.copyWith(status: status) : s)
        .toList();
    _locations[index] = location.withSlots(updatedSlots);
  }

  ParkingLocation addLocation({
    required String name,
    required String address,
    required double distanceKm,
    required double pricePerHour,
    required double rating,
  }) {
    final id = 'p${_locations.length + 1}';
    final slots = List<ParkingSlot>.generate(10, (i) {
      return ParkingSlot(
        id: '${id}slot${i + 1}',
        number: i + 1,
        floor: 'Ground',
        type: SlotType.car,
        status: SlotStatus.available,
      );
    });
    final location = ParkingLocation(
      id: id,
      name: name,
      address: address,
      distanceKm: distanceKm,
      pricePerHour: pricePerHour,
      rating: rating,
      isOpen: true,
      type: ParkingType.street,
      facilities: const ['CCTV', 'Security'],
      description:
          'Recently added smart parking location. Book a slot in advance and park hassle free.',
      openingHours: '24/7',
      slots: slots,
    );
    _locations.add(location);
    return location;
  }

  void updateLocation({
    required String id,
    String? name,
    String? address,
    double? distanceKm,
    double? pricePerHour,
    double? rating,
  }) {
    final index = _locations.indexWhere((l) => l.id == id);
    if (index == -1) return;
    final old = _locations[index];
    _locations[index] = ParkingLocation(
      id: old.id,
      name: name ?? old.name,
      address: address ?? old.address,
      distanceKm: distanceKm ?? old.distanceKm,
      pricePerHour: pricePerHour ?? old.pricePerHour,
      rating: rating ?? old.rating,
      isOpen: old.isOpen,
      type: old.type,
      facilities: old.facilities,
      description: old.description,
      imageUrl: old.imageUrl,
      openingHours: old.openingHours,
      slots: old.slots,
    );
  }

  void deleteLocation(String id) {
    _locations.removeWhere((l) => l.id == id);
  }
}