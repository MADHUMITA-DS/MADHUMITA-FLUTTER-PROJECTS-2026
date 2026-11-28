import 'package:flutter/material.dart';

/// Where a collection bus is right now.
enum BusStatus { available, onRoute, collecting, maintenance }

extension BusStatusInfo on BusStatus {
  String get label => switch (this) {
    BusStatus.available => 'Available',
    BusStatus.onRoute => 'On Route',
    BusStatus.collecting => 'Collecting Waste',
    BusStatus.maintenance => 'Maintenance',
  };

  Color get color => switch (this) {
    BusStatus.available => const Color(0xFF2E7D32),
    BusStatus.onRoute => const Color(0xFF0288D1),
    BusStatus.collecting => const Color(0xFFF9A825),
    BusStatus.maintenance => const Color(0xFFC62828),
  };

  IconData get icon => switch (this) {
    BusStatus.available => Icons.check_circle_outline,
    BusStatus.onRoute => Icons.route_outlined,
    BusStatus.collecting => Icons.delete_outline,
    BusStatus.maintenance => Icons.build_circle_outlined,
  };
}

/// A waste collection vehicle of the municipal recycling service.
class RecyclingBus {
  final String id;
  String busNumber;
  String driverName;
  String area;
  double capacityKg;

  /// How much waste is already loaded in the bus.
  double currentLoadKg;

  BusStatus status;
  DateTime nextPickup;

  RecyclingBus({
    required this.id,
    required this.busNumber,
    required this.driverName,
    required this.area,
    required this.capacityKg,
    required this.currentLoadKg,
    required this.status,
    required this.nextPickup,
  });

  /// How full the bus is, from 0 to 1.
  double get loadRatio =>
      capacityKg <= 0 ? 0 : (currentLoadKg / capacityKg).clamp(0.0, 1.0);

  String get loadLabel =>
      '${currentLoadKg.toStringAsFixed(0)} / ${capacityKg.toStringAsFixed(0)} kg';

  RecyclingBus copyWith({
    String? busNumber,
    String? driverName,
    String? area,
    double? capacityKg,
    double? currentLoadKg,
    BusStatus? status,
    DateTime? nextPickup,
  }) {
    return RecyclingBus(
      id: id,
      busNumber: busNumber ?? this.busNumber,
      driverName: driverName ?? this.driverName,
      area: area ?? this.area,
      capacityKg: capacityKg ?? this.capacityKg,
      currentLoadKg: currentLoadKg ?? this.currentLoadKg,
      status: status ?? this.status,
      nextPickup: nextPickup ?? this.nextPickup,
    );
  }
}
