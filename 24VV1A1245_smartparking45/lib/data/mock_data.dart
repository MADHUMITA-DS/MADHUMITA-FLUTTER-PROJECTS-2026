import '../models/parking_location.dart';
import '../models/parking_slot.dart';
import '../models/user.dart';
import '../models/vehicle.dart';

class MockData {
  MockData._();

  static const String currentUserId = 'u1';

  static const List<Vehicle> defaultVehicles = [
    Vehicle(
      id: 'v1',
      userId: 'u1',
      type: VehicleType.car,
      make: 'Hyundai',
      model: 'Creta',
      plateNumber: 'MH12 AB 1234',
      color: 'White',
    ),
    Vehicle(
      id: 'v2',
      userId: 'u1',
      type: VehicleType.bike,
      make: 'Honda',
      model: 'Activa',
      plateNumber: 'MH12 CD 5678',
      color: 'Red',
    ),
  ];

  static final User currentUser = User(
    id: 'u1',
    name: 'Rohit Sharma',
    email: 'rohit@smartpark.in',
    phone: '9876543210',
    vehicles: defaultVehicles,
    isAdmin: true,
    createdAt: DateTime(2025, 1, 15),
  );

  static final List<ParkingLocation> parkingLocations = [
    ParkingLocation(
      id: 'p1',
      name: 'City Center Parking',
      address: 'MG Road, Indore',
      distanceKm: 0.5,
      pricePerHour: 40,
      rating: 4.6,
      isOpen: true,
      type: ParkingType.mallParking,
      facilities: ['CCTV', 'Security', 'EV Charging', 'Covered', '24/7'],
      description:
          'Conveniently located in the heart of the city, City Center Parking offers secure covered parking with 24/7 surveillance and EV charging facilities.',
      openingHours: '24/7',
      slots: _cityCenterSlots(),
    ),

    ParkingLocation(
      id: 'p2',
      name: 'Central Mall Parking',
      address: 'Vijay Nagar, Indore',
      distanceKm: 1.2,
      pricePerHour: 55,
      rating: 4.3,
      isOpen: true,
      type: ParkingType.mall,
      facilities: ['CCTV', 'Security', 'Covered', 'Disabled Parking'],
      description:
          'Spacious multi-level parking attached to Central Mall. Ideal for shoppers with direct mall access and plenty of space.',
      openingHours: '10:00 AM - 10:00 PM',
      slots: _centralMallSlots(),
    ),

    ParkingLocation(
      id: 'p3',
      name: 'Railway Station Parking',
      address: 'Railway Station Road, Indore',
      distanceKm: 2.0,
      pricePerHour: 30,
      rating: 4.1,
      isOpen: true,
      type: ParkingType.railway,
      facilities: ['CCTV', 'Security', '24/7'],
      description:
          'Short-term and long-term parking right next to the railway station. Perfect for commuters and travelers.',
      openingHours: '24/7',
      slots: _railwaySlots(),
    ),

    ParkingLocation(
      id: 'p4',
      name: 'Airport Parking',
      address: 'Devi Ahilya Bai Holkar Airport, Indore',
      distanceKm: 7.5,
      pricePerHour: 70,
      rating: 4.8,
      isOpen: true,
      type: ParkingType.airport,
      facilities: [
        'CCTV',
        'Security',
        'EV Charging',
        'Disabled Parking',
        '24/7',
        'Covered',
      ],
      description:
          'Premium parking facility at the airport with valet service, EV charging and seamless access to terminal.',
      openingHours: '24/7',
      slots: _airportSlots(),
    ),

    ParkingLocation(
      id: 'p5',
      name: 'Tech Park Parking',
      address: 'AB Road, Indore',
      distanceKm: 3.8,
      pricePerHour: 25,
      rating: 4.4,
      isOpen: true,
      type: ParkingType.techPark,
      facilities: [
        'CCTV',
        'Security',
        'EV Charging',
        'Covered',
        'Disabled Parking',
      ],
      description:
          'Ample parking for IT professionals at the tech park. Budget-friendly hourly rates with excellent security.',
      openingHours: '24/7',
      slots: _techParkSlots(),
    ),
  ];

  static List<ParkingSlot> _cityCenterSlots() {
    final slots = <ParkingSlot>[];
    for (var i = 1; i <= 15; i++) {
      slots.add(ParkingSlot(
        id: 'p1s$i',
        number: i,
        floor: 'Ground',
        type: SlotType.car,
        status: i % 3 == 0 ? SlotStatus.occupied : SlotStatus.available,
      ));
    }
    for (var i = 16; i <= 25; i++) {
      slots.add(ParkingSlot(
        id: 'p1s$i',
        number: i,
        floor: 'Level 1',
        type: SlotType.car,
        status: i % 2 == 0 ? SlotStatus.occupied : SlotStatus.available,
      ));
    }
    slots.add(const ParkingSlot(
      id: 'p1s26',
      number: 26,
      floor: 'Level 1',
      type: SlotType.disabled,
      status: SlotStatus.occupied,
    ));
    slots.add(const ParkingSlot(
      id: 'p1s27',
      number: 27,
      floor: 'Level 1',
      type: SlotType.disabled,
      status: SlotStatus.available,
    ));
    slots.add(const ParkingSlot(
      id: 'p1s28',
      number: 28,
      floor: 'Level 1',
      type: SlotType.ev,
      status: SlotStatus.available,
    ));
    slots.add(const ParkingSlot(
      id: 'p1s29',
      number: 29,
      floor: 'Level 1',
      type: SlotType.ev,
      status: SlotStatus.occupied,
    ));
    slots.add(const ParkingSlot(
      id: 'p1s30',
      number: 30,
      floor: 'Level 1',
      type: SlotType.bike,
      status: SlotStatus.available,
    ));
    return slots;
  }

  static List<ParkingSlot> _centralMallSlots() {
    final slots = <ParkingSlot>[];
    for (var i = 1; i <= 10; i++) {
      slots.add(ParkingSlot(
        id: 'p2s$i',
        number: i,
        floor: 'Ground',
        type: SlotType.car,
        status: i % 4 == 0 ? SlotStatus.occupied : SlotStatus.available,
      ));
    }
    for (var i = 11; i <= 20; i++) {
      slots.add(ParkingSlot(
        id: 'p2s$i',
        number: i,
        floor: 'Level 1',
        type: SlotType.car,
        status: i % 2 != 0 ? SlotStatus.occupied : SlotStatus.available,
      ));
    }
    slots.add(const ParkingSlot(
      id: 'p2s21',
      number: 21,
      floor: 'Level 2',
      type: SlotType.disabled,
      status: SlotStatus.available,
    ));
    slots.add(const ParkingSlot(
      id: 'p2s22',
      number: 22,
      floor: 'Level 2',
      type: SlotType.ev,
      status: SlotStatus.available,
    ));
    slots.add(const ParkingSlot(
      id: 'p2s23',
      number: 23,
      floor: 'Level 2',
      type: SlotType.ev,
      status: SlotStatus.occupied,
    ));
    slots.add(const ParkingSlot(
      id: 'p2s24',
      number: 24,
      floor: 'Level 2',
      type: SlotType.bike,
      status: SlotStatus.available,
    ));
    slots.add(const ParkingSlot(
      id: 'p2s25',
      number: 25,
      floor: 'Level 2',
      type: SlotType.bike,
      status: SlotStatus.available,
    ));
    return slots;
  }

  static List<ParkingSlot> _railwaySlots() {
    final slots = <ParkingSlot>[];
    for (var i = 1; i <= 10; i++) {
      slots.add(ParkingSlot(
        id: 'p3s$i',
        number: i,
        floor: 'Ground',
        type: SlotType.car,
        status: i % 2 == 0 ? SlotStatus.occupied : SlotStatus.available,
      ));
    }
    for (var i = 11; i <= 20; i++) {
      slots.add(ParkingSlot(
        id: 'p3s$i',
        number: i,
        floor: 'Ground',
        type: SlotType.bike,
        status: i % 3 == 0 ? SlotStatus.occupied : SlotStatus.available,
      ));
    }
    return slots;
  }

  static List<ParkingSlot> _airportSlots() {
    final slots = <ParkingSlot>[];
    for (var i = 1; i <= 15; i++) {
      slots.add(ParkingSlot(
        id: 'p4s$i',
        number: i,
        floor: 'Ground',
        type: SlotType.car,
        status: i % 5 == 0 ? SlotStatus.occupied : SlotStatus.available,
      ));
    }
    slots.add(const ParkingSlot(
      id: 'p4s16',
      number: 16,
      floor: 'Level 1',
      type: SlotType.disabled,
      status: SlotStatus.available,
    ));
    slots.add(const ParkingSlot(
      id: 'p4s17',
      number: 17,
      floor: 'Level 1',
      type: SlotType.ev,
      status: SlotStatus.available,
    ));
    slots.add(const ParkingSlot(
      id: 'p4s18',
      number: 18,
      floor: 'Level 1',
      type: SlotType.ev,
      status: SlotStatus.occupied,
    ));
    return slots;
  }

  static List<ParkingSlot> _techParkSlots() {
    final slots = <ParkingSlot>[];
    for (var i = 1; i <= 15; i++) {
      slots.add(ParkingSlot(
        id: 'p5s$i',
        number: i,
        floor: 'Ground',
        type: SlotType.car,
        status: i % 3 != 0 ? SlotStatus.available : SlotStatus.occupied,
      ));
    }
    slots.add(const ParkingSlot(
      id: 'p5s16',
      number: 16,
      floor: 'Level 1',
      type: SlotType.disabled,
      status: SlotStatus.available,
    ));
    slots.add(const ParkingSlot(
      id: 'p5s17',
      number: 17,
      floor: 'Level 1',
      type: SlotType.ev,
      status: SlotStatus.available,
    ));
    slots.add(const ParkingSlot(
      id: 'p5s18',
      number: 18,
      floor: 'Level 1',
      type: SlotType.bike,
      status: SlotStatus.available,
    ));
    return slots;
  }
}
