import 'package:flutter/material.dart';

class AvailabilityEntry {
  final String volunteerId;
  final String day;
  final TimeOfDay startTime;
  final TimeOfDay endTime;

  const AvailabilityEntry({
    required this.volunteerId,
    required this.day,
    required this.startTime,
    required this.endTime,
  });

  bool get isValid => endTime.hour * 60 + endTime.minute >
      startTime.hour * 60 + startTime.minute;

  double get hours {
    final start = startTime.hour * 60 + startTime.minute;
    final end = endTime.hour * 60 + endTime.minute;
    final diff = end - start;
    return diff > 0 ? diff / 60.0 : 0;
  }

  AvailabilityEntry copyWith({
    String? day,
    TimeOfDay? startTime,
    TimeOfDay? endTime,
  }) {
    return AvailabilityEntry(
      volunteerId: volunteerId,
      day: day ?? this.day,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
    );
  }
}