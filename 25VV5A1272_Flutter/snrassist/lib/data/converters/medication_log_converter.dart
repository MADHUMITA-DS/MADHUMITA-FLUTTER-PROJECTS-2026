import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/medication_log.dart';
import 'firestore_converter.dart';

class MedicationLogConverter implements FirestoreConverter<MedicationLog> {
  const MedicationLogConverter();

  @override
  MedicationLog fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
    SnapshotOptions? options,
  ) {
    final data = snapshot.data() ?? const <String, dynamic>{};
    return MedicationLog.fromJson({'id': snapshot.id, ...data});
  }

  @override
  Map<String, Object?> toFirestore(MedicationLog value, SetOptions? options) {
    return value.toJson();
  }
}