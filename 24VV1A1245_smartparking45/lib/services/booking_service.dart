import '../models/booking.dart';
import '../models/booking_draft.dart';
import '../models/payment.dart';

class BookingService {
  static const double serviceFeeRate = 0.05;

  final List<Booking> _bookings = List.of(_seedBookings());

  static List<Booking> _seedBookings() {
    return [
      Booking(
        id: 'SPB-1001',
        userId: 'u1',
        locationId: 'p2',
        slotId: 'p2s1',
        vehicleId: 'v1',
        date: DateTime(2026, 9, 7),
        startTime: DateTime(2026, 9, 7, 11, 0),
        endTime: DateTime(2026, 9, 7, 13, 0),
        durationHours: 2,
        parkingFee: 110,
        serviceFee: 6,
        totalAmount: 116,
        status: BookingStatus.completed,
        createdAt: DateTime(2026, 9, 7, 10, 30),
        paymentMethod: 'UPI',
      ),
    ];
  }

  List<Booking> getByUser(String userId) {
    return _bookings
        .where((b) => b.userId == userId)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Booking getById(String id) {
    return _bookings.firstWhere((b) => b.id == id);
  }

  List<Booking> get all => List.unmodifiable(_bookings);

  Future<Booking> createBooking({
    required BookingDraft draft,
    required double parkingFee,
    required double serviceFee,
    required double totalAmount,
    required PaymentMethod paymentMethod,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    final id = 'SPB-${1000 + _bookings.length + 1}';
    final booking = Booking(
      id: id,
      userId: 'u1',
      locationId: draft.locationId,
      slotId: draft.slotId,
      vehicleId: draft.vehicleId,
      date: draft.date,
      startTime: draft.startTime,
      endTime: draft.endTime,
      durationHours: draft.durationHours,
      parkingFee: parkingFee,
      serviceFee: serviceFee,
      totalAmount: totalAmount,
      status: BookingStatus.upcoming,
      createdAt: DateTime.now(),
      paymentMethod: paymentMethod.label,
    );
    _bookings.add(booking);
    return booking;
  }

  Future<void> cancelBooking(String id) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    final index = _bookings.indexWhere((b) => b.id == id);
    if (index != -1) {
      _bookings[index] = _bookings[index].copyWith(status: BookingStatus.cancelled);
    }
  }
}