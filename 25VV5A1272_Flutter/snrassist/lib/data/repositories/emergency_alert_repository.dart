import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/emergency_alert.dart';
import '../converters/emergency_alert_converter.dart';
import '../firestore_paths.dart';

/// Firestore access for emergency alerts (SOS, voice, low battery, meds).
class EmergencyAlertRepository {
  EmergencyAlertRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;
  static const _converter = EmergencyAlertConverter();

  Stream<List<EmergencyAlert>> watchActiveAlertsForSenior(String seniorUid) {
    return _firestore
        .collection(FirestoreCollections.emergencyAlerts)
        .where('seniorId', isEqualTo: seniorUid)
        .where('isResolved', isEqualTo: false)
        .snapshots()
        .map(_fromSnapshot);
  }

  Stream<List<EmergencyAlert>> watchActiveAlertsForCaregivers(
    List<String> caregiverIds,
  ) {
    if (caregiverIds.isEmpty) return Stream.value(const []);
    return _firestore
        .collection(FirestoreCollections.emergencyAlerts)
        .where('caregiverIds', arrayContainsAny: caregiverIds)
        .where('isResolved', isEqualTo: false)
        .snapshots()
        .map(_fromSnapshot);
  }

  Stream<List<EmergencyAlert>> watchAllAlertsForSenior(String seniorUid) {
    return _firestore
        .collection(FirestoreCollections.emergencyAlerts)
        .where('seniorId', isEqualTo: seniorUid)
        .snapshots()
        .map(_fromSnapshot);
  }

  /// Full inbox across every senior linked to this caregiver, resolved or not.
  Stream<List<EmergencyAlert>> watchInboxForCaregivers(
    List<String> caregiverIds,
  ) {
    if (caregiverIds.isEmpty) return Stream.value(const []);
    return _firestore
        .collection(FirestoreCollections.emergencyAlerts)
        .where('caregiverIds', arrayContainsAny: caregiverIds)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((doc) => _converter.fromFirestore(doc, null))
          .toList()
        ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
      return list.take(200).toList();
    });
  }

  Future<void> raiseAlert(EmergencyAlert alert) {
    return _firestore
        .collection(FirestoreCollections.emergencyAlerts)
        .doc(alert.id)
        .set(alert.toJson());
  }

  /// True when an alert with the given deterministic id already exists —
  /// used by the health monitor to avoid duplicate-auto alerts.
  Future<bool> alertDocExists(String alertId) async {
    final snap = await _firestore
        .collection(FirestoreCollections.emergencyAlerts)
        .doc(alertId)
        .get();
    return snap.exists;
  }

  Future<void> attachVoiceMemo({
    required String alertId,
    required String base64,
  }) {
    return _firestore
        .collection(FirestoreCollections.emergencyAlerts)
        .doc(alertId)
        .update({'voiceBase64': base64});
  }

  Future<void> resolveAlert(String alertId) {
    return _firestore
        .collection(FirestoreCollections.emergencyAlerts)
        .doc(alertId)
        .update({'isResolved': true});
  }

  List<EmergencyAlert> _fromSnapshot(
    QuerySnapshot<Map<String, dynamic>> snap,
  ) {
    final list = snap.docs
        .map((doc) => _converter.fromFirestore(doc, null))
        .toList();
    list.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return list;
  }
}