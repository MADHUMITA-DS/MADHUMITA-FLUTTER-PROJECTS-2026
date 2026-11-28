import 'package:cloud_firestore/cloud_firestore.dart';

import 'enums.dart';
import 'geo_coordinate.dart';

class EmergencyAlert {
  const EmergencyAlert({
    required this.id,
    required this.seniorId,
    required this.caregiverIds,
    required this.type,
    this.location,
    this.voiceBase64,
    required this.timestamp,
    this.isResolved = false,
  });

  final String id;
  final String seniorId;
  final List<String> caregiverIds;
  final EmergencyAlertType type;
  final GeoCoordinate? location;
  final String? voiceBase64;
  final DateTime timestamp;
  final bool isResolved;

  factory EmergencyAlert.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic>? location =
        json['location'] as Map<String, dynamic>?;
    return EmergencyAlert(
      id: json['id'] as String? ?? '',
      seniorId: json['seniorId'] as String? ?? '',
      caregiverIds:
          ((json['caregiverIds'] as List<dynamic>?) ?? const []).cast<String>(),
      type: EmergencyAlertType.fromName(json['type'] as String?),
      location: location == null ? null : GeoCoordinate.fromJson(location),
      voiceBase64: json['voiceBase64'] as String?,
      timestamp: _toDateTime(json['timestamp']) ?? DateTime.now(),
      isResolved: json['isResolved'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'seniorId': seniorId,
      'caregiverIds': caregiverIds,
      'type': type.name,
      'location': location?.toJson(),
      'voiceBase64': voiceBase64,
      'timestamp': Timestamp.fromDate(timestamp),
      'isResolved': isResolved,
    };
  }

  EmergencyAlert copyWith({
    String? id,
    String? seniorId,
    List<String>? caregiverIds,
    EmergencyAlertType? type,
    GeoCoordinate? location,
    String? voiceBase64,
    DateTime? timestamp,
    bool? isResolved,
    bool clearLocation = false,
    bool clearVoiceBase64 = false,
  }) {
    return EmergencyAlert(
      id: id ?? this.id,
      seniorId: seniorId ?? this.seniorId,
      caregiverIds: caregiverIds ?? this.caregiverIds,
      type: type ?? this.type,
      location: clearLocation ? null : (location ?? this.location),
      voiceBase64: clearVoiceBase64
          ? null
          : (voiceBase64 ?? this.voiceBase64),
      timestamp: timestamp ?? this.timestamp,
      isResolved: isResolved ?? this.isResolved,
    );
  }

  @override
  String toString() =>
      'EmergencyAlert(id: $id, type: ${type.name}, resolved: $isResolved)';
}

DateTime? _toDateTime(dynamic value) {
  if (value is DateTime) return value;
  if (value is Timestamp) return value.toDate();
  if (value is String) return DateTime.tryParse(value);
  return null;
}