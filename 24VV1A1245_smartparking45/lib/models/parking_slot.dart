enum SlotStatus { available, occupied, reserved, selected }

enum SlotType { car, bike, ev, disabled }

class ParkingSlot {
  final String id;
  final int number;
  final String floor;
  final SlotType type;
  final SlotStatus status;

  const ParkingSlot({
    required this.id,
    required this.number,
    required this.floor,
    required this.type,
    required this.status,
  });

  ParkingSlot copyWith({SlotStatus? status}) {
    return ParkingSlot(
      id: id,
      number: number,
      floor: floor,
      type: type,
      status: status ?? this.status,
    );
  }

  String get typeLabel {
    switch (type) {
      case SlotType.car:
        return 'Car';
      case SlotType.bike:
        return 'Bike';
      case SlotType.ev:
        return 'EV';
      case SlotType.disabled:
        return 'Disabled';
    }
  }
}
