import 'package:flutter/material.dart';

import 'waste_record.dart';

/// Life cycle of a pickup request.
///
/// The user creates a [pending] request and the admin moves it forward until
/// it is [completed]. A request can also be [cancelled] at any time.
enum PickupStatus { pending, assigned, pickedUp, completed, cancelled }

extension PickupStatusInfo on PickupStatus {
  String get label => switch (this) {
    PickupStatus.pending => 'Pending',
    PickupStatus.assigned => 'Assigned',
    PickupStatus.pickedUp => 'Picked Up',
    PickupStatus.completed => 'Completed',
    PickupStatus.cancelled => 'Cancelled',
  };

  Color get color => switch (this) {
    PickupStatus.pending => const Color(0xFFF9A825),
    PickupStatus.assigned => const Color(0xFF0288D1),
    PickupStatus.pickedUp => const Color(0xFF7E57C2),
    PickupStatus.completed => const Color(0xFF2E7D32),
    PickupStatus.cancelled => const Color(0xFFC62828),
  };

  IconData get icon => switch (this) {
    PickupStatus.pending => Icons.hourglass_top_outlined,
    PickupStatus.assigned => Icons.local_shipping_outlined,
    PickupStatus.pickedUp => Icons.inventory_2_outlined,
    PickupStatus.completed => Icons.check_circle_outline,
    PickupStatus.cancelled => Icons.cancel_outlined,
  };

  /// Position inside the progress bar (Pending -> Assigned -> Picked Up -> Completed).
  /// A cancelled request is not part of the progress bar.
  int get step => switch (this) {
    PickupStatus.pending => 0,
    PickupStatus.assigned => 1,
    PickupStatus.pickedUp => 2,
    PickupStatus.completed => 3,
    PickupStatus.cancelled => -1,
  };
}

/// The steps shown in the visual progress indicator of a request.
const List<String> pickupSteps = [
  'Pending',
  'Assigned',
  'Picked Up',
  'Completed',
];

/// A waste collection request created by a user.
class PickupRequest {
  final String id;
  final String userId;
  String userName;
  WasteCategory category;
  double weightKg;
  String address;
  String area;
  DateTime pickupDate;

  /// Stored as text such as "10:00 AM" - keeps the form simple.
  String pickupTime;
  String instructions;
  PickupStatus status;

  /// Bus assigned by the admin (null until the request is assigned).
  String? busNumber;

  final DateTime createdAt;

  PickupRequest({
    required this.id,
    required this.userId,
    required this.userName,
    required this.category,
    required this.weightKg,
    required this.address,
    required this.area,
    required this.pickupDate,
    required this.pickupTime,
    this.instructions = '',
    this.status = PickupStatus.pending,
    this.busNumber,
    required this.createdAt,
  });

  bool get isOpen =>
      status != PickupStatus.completed && status != PickupStatus.cancelled;

  PickupRequest copyWith({
    WasteCategory? category,
    double? weightKg,
    String? address,
    String? area,
    DateTime? pickupDate,
    String? pickupTime,
    String? instructions,
    PickupStatus? status,
    String? busNumber,
  }) {
    return PickupRequest(
      id: id,
      userId: userId,
      userName: userName,
      category: category ?? this.category,
      weightKg: weightKg ?? this.weightKg,
      address: address ?? this.address,
      area: area ?? this.area,
      pickupDate: pickupDate ?? this.pickupDate,
      pickupTime: pickupTime ?? this.pickupTime,
      instructions: instructions ?? this.instructions,
      status: status ?? this.status,
      busNumber: busNumber ?? this.busNumber,
      createdAt: createdAt,
    );
  }
}
