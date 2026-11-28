import 'package:cloud_firestore/cloud_firestore.dart';

import 'enums.dart';

class MedicationLog {
  const MedicationLog({
    required this.id,
    required this.medicationId,
    required this.seniorId,
    required this.scheduledTime,
    this.status = MedicationStatus.pending,
    this.respondedAt,
  });

  final String id;
  final String medicationId;
  final String seniorId;
  final DateTime scheduledTime;
  final MedicationStatus status;
  final DateTime? respondedAt;

  bool get isTaken => status == MedicationStatus.taken;
  bool get isSkipped => status == MedicationStatus.skipped;
  bool get isPending => status == MedicationStatus.pending;

  factory MedicationLog.fromJson(Map<String, dynamic> json) {
    return MedicationLog(
      id: json['id'] as String? ?? '',
      medicationId: json['medicationId'] as String? ?? '',
      seniorId: json['seniorId'] as String? ?? '',
      scheduledTime: _toDateTime(json['scheduledTime']) ?? DateTime.now(),
      status: MedicationStatus.fromName(json['status'] as String?),
      respondedAt: _toDateTime(json['respondedAt']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'medicationId': medicationId,
      'seniorId': seniorId,
      'scheduledTime': Timestamp.fromDate(scheduledTime),
      'status': status.name,
      'respondedAt': respondedAt == null ? null : Timestamp.fromDate(respondedAt!),
    };
  }

  MedicationLog copyWith({
    String? id,
    String? medicationId,
    String? seniorId,
    DateTime? scheduledTime,
    MedicationStatus? status,
    DateTime? respondedAt,
    bool clearRespondedAt = false,
  }) {
    return MedicationLog(
      id: id ?? this.id,
      medicationId: medicationId ?? this.medicationId,
      seniorId: seniorId ?? this.seniorId,
      scheduledTime: scheduledTime ?? this.scheduledTime,
      status: status ?? this.status,
      respondedAt: clearRespondedAt ? null : (respondedAt ?? this.respondedAt),
    );
  }

  @override
  String toString() =>
      'MedicationLog(id: $id, status: ${status.name}, scheduled: $scheduledTime)';
}

DateTime? _toDateTime(dynamic value) {
  if (value is DateTime) return value;
  if (value is Timestamp) return value.toDate();
  if (value is String) return DateTime.tryParse(value);
  return null;
}