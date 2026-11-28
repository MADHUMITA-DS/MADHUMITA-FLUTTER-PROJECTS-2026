import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:snrassist/models/benefit.dart';
import 'package:snrassist/models/emergency_alert.dart';
import 'package:snrassist/models/enums.dart';
import 'package:snrassist/models/geo_coordinate.dart';
import 'package:snrassist/models/medication.dart';
import 'package:snrassist/models/medication_log.dart';
import 'package:snrassist/models/user.dart';

void main() {
  group('enums', () {
    test('parse all enum values by name', () {
      expect(UserRole.fromName('senior'), UserRole.senior);
      expect(UserRole.fromName('caregiver'), UserRole.caregiver);
      expect(UserRole.fromName('garbage'), UserRole.senior);

      expect(MedicationStatus.fromName('taken'), MedicationStatus.taken);
      expect(MedicationStatus.fromName('skipped'), MedicationStatus.skipped);
      expect(MedicationStatus.fromName('pending'), MedicationStatus.pending);

      expect(EmergencyAlertType.fromName('sos_tap'), EmergencyAlertType.sosTap);
      expect(EmergencyAlertType.fromName('voice_message'),
          EmergencyAlertType.voiceMessage);
      expect(EmergencyAlertType.fromName('low_battery'),
          EmergencyAlertType.lowBattery);
      expect(EmergencyAlertType.fromName('med_missed'),
          EmergencyAlertType.medMissed);

      expect(BenefitCategory.fromName('bus'), BenefitCategory.bus);
      expect(BenefitCategory.fromName('railway'), BenefitCategory.railway);
      expect(BenefitCategory.fromName('temple'), BenefitCategory.temple);
      expect(BenefitCategory.fromName('hospital'), BenefitCategory.hospital);
    });
  });

  group('User', () {
    test('round-trips through toJson/fromJson', () {
      final user = User(
        uid: 'u1',
        name: 'Rama Murthy',
        role: UserRole.senior,
        email: 'rama@example.com',
        phone: '+919999999999',
        linkedUids: ['c1'],
        batteryLevel: 67,
        isLocationSharing: true,
        lastLocation: const GeoCoordinate(latitude: 17.72, longitude: 83.30),
        lastLocationTimestamp: DateTime.utc(2026, 1, 1, 10, 30),
        fcmToken: 'tok',
        createdAt: DateTime.utc(2026, 1, 1),
      );

      final restored = User.fromJson(user.toJson());
      expect(restored.uid, user.uid);
      expect(restored.name, user.name);
      expect(restored.role, user.role);
      expect(restored.batteryLevel, user.batteryLevel);
      expect(restored.isLocationSharing, user.isLocationSharing);
      expect(restored.lastLocation, user.lastLocation);
      expect(
        restored.lastLocationTimestamp?.millisecondsSinceEpoch,
        user.lastLocationTimestamp?.millisecondsSinceEpoch,
      );
      expect(
        restored.createdAt?.millisecondsSinceEpoch,
        user.createdAt?.millisecondsSinceEpoch,
      );
      expect(restored.isSenior, isTrue);
    });

    test('applies sensible defaults for missing fields', () {
      final user = User.fromJson({'uid': 'u2'});
      expect(user.role, UserRole.senior);
      expect(user.batteryLevel, 85);
      expect(user.isLocationSharing, isTrue);
      expect(user.lastLocation, isNull);
    });
  });

  group('Medication', () {
    test('round-trips scheduled times and lists', () {
      final med = Medication(
        id: 'm1',
        seniorId: 'u1',
        createdBy: 'c1',
        name: 'Metformin',
        dosage: '500mg',
        scheduleTimes: const ['09:00', '13:00', '21:00'],
        instructions: 'Take with warm water after breakfast',
        dos: const ['Take after food'],
        donts: const ['Do not take on empty stomach'],
        isActive: true,
      );

      final restored = Medication.fromJson(med.toJson());
      expect(restored.id, med.id);
      expect(restored.name, med.name);
      expect(restored.scheduleTimes, med.scheduleTimes);
      expect(restored.dos, med.dos);
      expect(restored.donts, med.donts);
      expect(restored.isActive, isTrue);
    });
  });

  group('MedicationLog', () {
    test('round-trips timestamps and status', () {
      final log = MedicationLog(
        id: 'l1',
        medicationId: 'm1',
        seniorId: 'u1',
        scheduledTime: DateTime.utc(2026, 1, 1, 9, 0),
        status: MedicationStatus.taken,
        respondedAt: DateTime.utc(2026, 1, 1, 9, 5),
      );

      final restored = MedicationLog.fromJson(log.toJson());
      expect(restored.id, log.id);
      expect(restored.status, MedicationStatus.taken);
      expect(
        restored.scheduledTime.millisecondsSinceEpoch,
        log.scheduledTime.millisecondsSinceEpoch,
      );
      expect(
        restored.respondedAt?.millisecondsSinceEpoch,
        log.respondedAt?.millisecondsSinceEpoch,
      );
      expect(restored.isTaken, isTrue);
    });
  });

  group('EmergencyAlert', () {
    test('round-trips type, location and audio memo', () {
      final alert = EmergencyAlert(
        id: 'a1',
        seniorId: 'u1',
        caregiverIds: const ['c1'],
        type: EmergencyAlertType.voiceMessage,
        location: const GeoCoordinate(latitude: 17.72, longitude: 83.30),
        voiceBase64: base64Encode(utf8.encode('emergency memo')),
        timestamp: DateTime.utc(2026, 1, 1, 2, 0),
      );

      final restored = EmergencyAlert.fromJson(alert.toJson());
      expect(restored.id, alert.id);
      expect(restored.type, EmergencyAlertType.voiceMessage);
      expect(restored.location, alert.location);
      expect(restored.voiceBase64, alert.voiceBase64);
      expect(
        restored.timestamp.millisecondsSinceEpoch,
        alert.timestamp.millisecondsSinceEpoch,
      );
      expect(restored.isResolved, isFalse);
    });
  });

  group('Benefit', () {
    test('round-trips benefit fields', () {
      final benefit = Benefit(
        id: 'b1',
        category: BenefitCategory.railway,
        title: 'Senior Citizen Railway Concession',
        discountDescription: '40% off base fare',
        eligibility: '60+ with ID proof',
        howToAvail: 'Show ID at reservation counter',
        verificationDocType: 'Aadhaar / Voter ID',
      );

      final restored = Benefit.fromJson(benefit.toJson());
      expect(restored.id, benefit.id);
      expect(restored.category, BenefitCategory.railway);
      expect(restored.title, benefit.title);
      expect(restored.discountDescription, benefit.discountDescription);
    });
  });
}