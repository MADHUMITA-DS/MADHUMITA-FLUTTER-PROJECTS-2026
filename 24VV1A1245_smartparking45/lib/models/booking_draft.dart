import 'payment.dart';

class BookingDraft {
  final String locationId;
  final String slotId;
  final String vehicleId;
  final DateTime date;
  final DateTime startTime;
  final int durationHours;
  final PaymentMethod? paymentMethod;

  const BookingDraft({
    required this.locationId,
    required this.slotId,
    required this.vehicleId,
    required this.date,
    required this.startTime,
    required this.durationHours,
    this.paymentMethod,
  });

  DateTime get endTime => startTime.add(Duration(hours: durationHours));

  BookingDraft copyWith({
    String? locationId,
    String? slotId,
    String? vehicleId,
    DateTime? date,
    DateTime? startTime,
    int? durationHours,
    PaymentMethod? paymentMethod,
  }) {
    return BookingDraft(
      locationId: locationId ?? this.locationId,
      slotId: slotId ?? this.slotId,
      vehicleId: vehicleId ?? this.vehicleId,
      date: date ?? this.date,
      startTime: startTime ?? this.startTime,
      durationHours: durationHours ?? this.durationHours,
      paymentMethod: paymentMethod ?? this.paymentMethod,
    );
  }
}