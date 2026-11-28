class Booking {
  final int? id;
  final int rideId;
  final String userId;
  final String driverName;
  final String vehicle;
  final String fromLocation;
  final String toLocation;
  final double? fromLatitude;
  final double? fromLongitude;
  final double? toLatitude;
  final double? toLongitude;
  final String date;
  final String time;
  final double pricePerSeat;
  final int seatsBooked;
  final double totalPrice;
  final String status;
  final String createdAt;

  const Booking({
    this.id,
    required this.rideId,
    required this.userId,
    required this.driverName,
    required this.vehicle,
    required this.fromLocation,
    required this.toLocation,
    this.fromLatitude,
    this.fromLongitude,
    this.toLatitude,
    this.toLongitude,
    required this.date,
    required this.time,
    required this.pricePerSeat,
    required this.seatsBooked,
    required this.totalPrice,
    required this.status,
    required this.createdAt,
  });

  factory Booking.fromMap(Map<String, Object?> map) {
    return Booking(
      id: map['bookingId'] as int?,
      rideId: map['rideId'] as int,
      userId: (map['userId'] as String?) ?? '',
      driverName: map['driverName'] as String,
      vehicle: map['vehicle'] as String,
      fromLocation: map['fromLocation'] as String,
      toLocation: map['toLocation'] as String,
      fromLatitude: (map['fromLatitude'] as num?)?.toDouble(),
      fromLongitude: (map['fromLongitude'] as num?)?.toDouble(),
      toLatitude: (map['toLatitude'] as num?)?.toDouble(),
      toLongitude: (map['toLongitude'] as num?)?.toDouble(),
      date: map['date'] as String,
      time: map['time'] as String,
      pricePerSeat: (map['pricePerSeat'] as num).toDouble(),
      seatsBooked: map['seatsBooked'] as int,
      totalPrice: (map['totalPrice'] as num).toDouble(),
      status: map['status'] as String,
      createdAt: map['createdAt'] as String,
    );
  }

  bool get isCancelled => status == 'cancelled';
}
