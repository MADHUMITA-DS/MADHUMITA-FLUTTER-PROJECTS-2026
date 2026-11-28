import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/medication.dart';
import 'firestore_converter.dart';

class MedicationConverter implements FirestoreConverter<Medication> {
  const MedicationConverter();

  @override
  Medication fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
    SnapshotOptions? options,
  ) {
    final data = snapshot.data() ?? const <String, dynamic>{};
    return Medication.fromJson({'id': snapshot.id, ...data});
  }

  @override
  Map<String, Object?> toFirestore(Medication value, SetOptions? options) {
    return value.toJson();
  }
}