import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/emergency_alert.dart';
import 'firestore_converter.dart';

class EmergencyAlertConverter implements FirestoreConverter<EmergencyAlert> {
  const EmergencyAlertConverter();

  @override
  EmergencyAlert fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
    SnapshotOptions? options,
  ) {
    final data = snapshot.data() ?? const <String, dynamic>{};
    return EmergencyAlert.fromJson({'id': snapshot.id, ...data});
  }

  @override
  Map<String, Object?> toFirestore(
    EmergencyAlert value,
    SetOptions? options,
  ) {
    return value.toJson();
  }
}