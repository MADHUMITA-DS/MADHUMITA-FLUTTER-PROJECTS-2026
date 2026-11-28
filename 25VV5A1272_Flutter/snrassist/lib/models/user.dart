import 'package:cloud_firestore/cloud_firestore.dart';

import 'enums.dart';
import 'geo_coordinate.dart';

class User {
  const User({
    required this.uid,
    this.name = '',
    this.role = UserRole.senior,
    this.email = '',
    this.phone = '',
    this.linkedUids = const [],
    this.batteryLevel = 85,
    this.isLocationSharing = true,
    this.lastLocation,
    this.lastLocationTimestamp,
    this.fcmToken = '',
    this.notificationsEnabled = true,
    this.createdAt,
  });

  final String uid;
  final String name;
  final UserRole role;
  final String email;
  final String phone;
  final List<String> linkedUids;
  final int batteryLevel;
  final bool isLocationSharing;
  final GeoCoordinate? lastLocation;
  final DateTime? lastLocationTimestamp;
  final String fcmToken;
  final bool notificationsEnabled;
  final DateTime? createdAt;

  bool get isSenior => role == UserRole.senior;
  bool get isCaregiver => role == UserRole.caregiver;

  factory User.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic>? lastLocation =
        json['lastLocation'] as Map<String, dynamic>?;
    final notificationsData = json['notifications'] as Map<String, dynamic>?;
    return User(
      uid: json['uid'] as String? ?? '',
      name: json['name'] as String? ?? '',
      role: UserRole.fromName(json['role'] as String?),
      email: json['email'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      linkedUids:
          ((json['linkedUids'] as List<dynamic>?) ?? const []).cast<String>(),
      batteryLevel: json['batteryLevel'] as int? ?? 85,
      isLocationSharing: json['isLocationSharing'] as bool? ?? true,
      lastLocation: lastLocation == null
          ? null
          : GeoCoordinate.fromJson(lastLocation),
      lastLocationTimestamp: _toDateTime(lastLocation?['timestamp']),
      fcmToken: json['fcmToken'] as String? ?? '',
      notificationsEnabled:
          (notificationsData?['remindersEnabled'] as bool?) ?? true,
      createdAt: _toDateTime(json['createdAt']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'uid': uid,
      'name': name,
      'role': role.name,
      'email': email,
      'phone': phone,
      'linkedUids': linkedUids,
      'batteryLevel': batteryLevel,
      'isLocationSharing': isLocationSharing,
      'lastLocation': lastLocation == null
          ? null
          : {
              ...lastLocation!.toJson(),
              'timestamp': _toTimestamp(lastLocationTimestamp),
            },
      'fcmToken': fcmToken,
      'notifications': {
        'remindersEnabled': notificationsEnabled,
      },
      'createdAt': _toTimestamp(createdAt),
    };
  }

  User copyWith({
    String? uid,
    String? name,
    UserRole? role,
    String? email,
    String? phone,
    List<String>? linkedUids,
    int? batteryLevel,
    bool? isLocationSharing,
    GeoCoordinate? lastLocation,
    DateTime? lastLocationTimestamp,
    String? fcmToken,
    bool? notificationsEnabled,
    DateTime? createdAt,
    bool clearLastLocation = false,
  }) {
    return User(
      uid: uid ?? this.uid,
      name: name ?? this.name,
      role: role ?? this.role,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      linkedUids: linkedUids ?? this.linkedUids,
      batteryLevel: batteryLevel ?? this.batteryLevel,
      isLocationSharing: isLocationSharing ?? this.isLocationSharing,
      lastLocation: clearLastLocation ? null : (lastLocation ?? this.lastLocation),
      lastLocationTimestamp: clearLastLocation
          ? null
          : (lastLocationTimestamp ?? this.lastLocationTimestamp),
      fcmToken: fcmToken ?? this.fcmToken,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  String toString() => 'User(uid: $uid, name: $name, role: ${role.name})';
}

DateTime? _toDateTime(dynamic value) {
  if (value is DateTime) return value;
  if (value is Timestamp) return value.toDate();
  if (value is String) return DateTime.tryParse(value);
  return null;
}

Object? _toTimestamp(DateTime? value) {
  return value == null ? null : Timestamp.fromDate(value);
}