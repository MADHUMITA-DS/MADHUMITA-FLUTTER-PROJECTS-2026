import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/enums.dart';
import '../../models/medication.dart';
import '../../models/medication_log.dart';
import '../converters/medication_converter.dart';
import '../converters/medication_log_converter.dart';
import '../firestore_paths.dart';

/// Firestore access for medications and their adherence logs.
class MedicationRepository {
  MedicationRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;
  static const _medConverter = MedicationConverter();
  static const _logConverter = MedicationLogConverter();

  Stream<List<Medication>> watchActiveMedsForSenior(String seniorUid) {
    return _firestore
        .collection(FirestoreCollections.medications)
        .where('seniorId', isEqualTo: seniorUid)
        .where('isActive', isEqualTo: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => _medConverter.fromFirestore(doc, null))
            .toList());
  }

  /// All medications for a senior, active or paused — used by the caregiver's
  /// medication management hub.
  Stream<List<Medication>> watchAllMedsForSenior(String seniorUid) {
    return _firestore
        .collection(FirestoreCollections.medications)
        .where('seniorId', isEqualTo: seniorUid)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => _medConverter.fromFirestore(doc, null))
            .toList());
  }

  Stream<List<MedicationLog>> watchLogsForSenior(String seniorUid) {
    return _firestore
        .collection(FirestoreCollections.medicationLogs)
        .where('seniorId', isEqualTo: seniorUid)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => _logConverter.fromFirestore(doc, null))
            .toList());
  }

  /// One-shot active medications — used by the health monitor sweep.
  Future<List<Medication>> fetchActiveMedsForSenior(String seniorUid) async {
    final snap = await _firestore
        .collection(FirestoreCollections.medications)
        .where('seniorId', isEqualTo: seniorUid)
        .where('isActive', isEqualTo: true)
        .get();
    return snap.docs
        .map((doc) => _medConverter.fromFirestore(doc, null))
        .toList();
  }

  /// One-shot adherence logs since [since] — used by the health monitor sweep.
  Future<List<MedicationLog>> fetchLogsForSeniorSince(
    String seniorUid,
    DateTime since,
  ) async {
    final snap = await _firestore
        .collection(FirestoreCollections.medicationLogs)
        .where('seniorId', isEqualTo: seniorUid)
        .where('scheduledTime', isGreaterThan: Timestamp.fromDate(since))
        .get();
    return snap.docs
        .map((doc) => _logConverter.fromFirestore(doc, null))
        .toList();
  }

  /// Records (or overrides) the response for one scheduled dose, idempotently.
  Future<void> recordResponse({
    required Medication medication,
    required DateTime scheduledTime,
    required MedicationStatus status,
  }) {
    final log = MedicationLog(
      id: logIdFor(medication.id, scheduledTime),
      medicationId: medication.id,
      seniorId: medication.seniorId,
      scheduledTime: scheduledTime,
      status: status,
      respondedAt: DateTime.now(),
    );
    return _firestore
        .collection(FirestoreCollections.medicationLogs)
        .doc(log.id)
        .set(log.toJson(), SetOptions(merge: true));
  }

  /// Creates a medication document, assigning a fresh document id.
  Future<void> addMedication(Medication medication) {
    final ref = _firestore.collection(FirestoreCollections.medications).doc();
    return ref.set(medication.copyWith(id: ref.id).toJson());
  }

  /// Updates an existing medication document.
  Future<void> updateMedication(Medication medication) {
    return _firestore
        .collection(FirestoreCollections.medications)
        .doc(medication.id)
        .update(medication.toJson());
  }

  /// Deletes a medication document (and its past logs by reference are kept).
  Future<void> deleteMedication(String medicationId) {
    return _firestore
        .collection(FirestoreCollections.medications)
        .doc(medicationId)
        .delete();
  }

  /// Deterministic log document id for a given dose slot, shared with the UI.
  static String logIdFor(String medicationId, DateTime scheduledTime) {
    String p2(int v) => v.toString().padLeft(2, '0');
    return '${medicationId}_${scheduledTime.year}_${p2(scheduledTime.month)}'
        '_${p2(scheduledTime.day)}_${p2(scheduledTime.hour)}'
        '${p2(scheduledTime.minute)}';
  }
}