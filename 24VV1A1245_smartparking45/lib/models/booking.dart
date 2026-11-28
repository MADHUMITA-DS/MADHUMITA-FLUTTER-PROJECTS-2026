enum BookingStatus { upcoming, active, completed, cancelled }

class Booking {
  final String id;
  final String userId;
  final String locationId;
  final String slotId;
  final String vehicleId;
  final DateTime date;
  final DateTime startTime;
  final DateTime endTime;
  final int durationHours;
  final double parkingFee;
  final double serviceFee;
  final double totalAmount;
  final BookingStatus status;
  final DateTime createdAt;
  final String paymentMethod;

  const Booking({
    required this.id,
    required this.userId,
    required this.locationId,
    required this.slotId,
    required this.vehicleId,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.durationHours,
    required this.parkingFee,
    required this.serviceFee,
    required this.totalAmount,
    required this.status,
    required this.createdAt,
    required this.paymentMethod,
  });

  Booking copyWith({BookingStatus? status}) {
    return Booking(
      id: id,
      userId: userId,
      locationId: locationId,
      slotId: slotId,
      vehicleId: vehicleId,
      date: date,
      startTime: startTime,
      endTime: endTime,
      durationHours: durationHours,
      parkingFee: parkingFee,
      serviceFee: serviceFee,
      totalAmount: totalAmount,
      status: status ?? this.status,
      createdAt: createdAt,
      paymentMethod: paymentMethod,
    );
  }
}