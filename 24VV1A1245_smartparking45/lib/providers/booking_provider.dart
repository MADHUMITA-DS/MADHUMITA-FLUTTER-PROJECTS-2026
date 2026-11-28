import 'package:flutter/foundation.dart';
import '../models/app_notification.dart';
import '../models/booking.dart';
import '../models/booking_draft.dart';
import '../models/payment.dart';
import '../services/booking_service.dart';
import '../services/notification_service.dart';
import '../services/parking_service.dart';
import '../utils/formatters.dart';

class BookingProvider extends ChangeNotifier {
  final BookingService _bookingService;
  final NotificationService _notificationService;
  final ParkingService _parkingService;

  BookingDraft? _draft;
  bool _isProcessing = false;

  BookingProvider({
    BookingService? bookingService,
    NotificationService? notificationService,
    ParkingService? parkingService,
  })  : _bookingService = bookingService ?? BookingService(),
        _notificationService = notificationService ?? NotificationService(),
        _parkingService = parkingService ?? ParkingService();

  BookingDraft? get draft => _draft;
  bool get isProcessing => _isProcessing;

  List<Booking> get bookings => _bookingService.getByUser('u1');
  List<Booking> get upcoming =>
      bookings.where((b) => b.status == BookingStatus.upcoming).toList();
  List<Booking> get active =>
      bookings.where((b) => b.status == BookingStatus.active).toList();
  List<Booking> get completed =>
      bookings.where((b) => b.status == BookingStatus.completed).toList();
  List<Booking> get cancelled =>
      bookings.where((b) => b.status == BookingStatus.cancelled).toList();

  Booking? get lastBooking => bookings.isNotEmpty ? bookings.first : null;

  Booking getById(String id) => _bookingService.getById(id);

  ParkingService get parkingService => _parkingService;

  double get pricePerHour {
    try {
      return _parkingService.getById(_draft!.locationId).pricePerHour;
    } catch (_) {
      return 0;
    }
  }

  double get parkingFee => pricePerHour * (_draft?.durationHours ?? 0);
  double get serviceFee =>
      (parkingFee * BookingService.serviceFeeRate).roundToDouble();
  double get totalAmount => parkingFee + serviceFee;

  void startDraft({
    required String locationId,
    required String slotId,
    required String vehicleId,
    required DateTime date,
    required DateTime startTime,
    required int durationHours,
  }) {
    _draft = BookingDraft(
      locationId: locationId,
      slotId: slotId,
      vehicleId: vehicleId,
      date: date,
      startTime: startTime,
      durationHours: durationHours,
    );
    notifyListeners();
  }

  void clearDraft() {
    _draft = null;
    notifyListeners();
  }

  Future<Booking?> confirmPayment(PaymentMethod method) async {
    final draft = _draft;
    if (draft == null || _isProcessing) return null;

    _isProcessing = true;
    notifyListeners();

    // Simulate a payment gateway delay.
    await Future<void>.delayed(const Duration(milliseconds: 1200));

    final booking = await _bookingService.createBooking(
      draft: draft.copyWith(paymentMethod: method),
      parkingFee: parkingFee,
      serviceFee: serviceFee,
      totalAmount: totalAmount,
      paymentMethod: method,
    );

    _parkingService.reserveSlot(draft.locationId, draft.slotId);

    _notificationService.add(
      title: 'Booking confirmed',
      body:
          'Your slot at ${_parkingService.getById(draft.locationId).name} '
          '(Slot ${_slotNumber(draft.slotId)}) is reserved for '
          '${Formatters.dateTime(draft.startTime)}.',
      type: NotificationType.booking,
    );

    _draft = null;
    _isProcessing = false;
    notifyListeners();
    return booking;
  }

  Future<void> cancelBooking(Booking booking) async {
    await _bookingService.cancelBooking(booking.id);
    _parkingService.releaseSlot(booking.locationId, booking.slotId);
    _notificationService.add(
      title: 'Booking cancelled',
      body: 'Your booking ${booking.id} has been cancelled.',
      type: NotificationType.expiry,
    );
    notifyListeners();
  }

  String _slotNumber(String slotId) {
    return slotId.replaceAll(RegExp(r'[^0-9]'), '');
  }
}