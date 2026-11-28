import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/benefit.dart';
import 'firestore_converter.dart';

class BenefitConverter implements FirestoreConverter<Benefit> {
  const BenefitConverter();

  @override
  Benefit fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
    SnapshotOptions? options,
  ) {
    final data = snapshot.data() ?? const <String, dynamic>{};
    return Benefit.fromJson({'id': snapshot.id, ...data});
  }

  @override
  Map<String, Object?> toFirestore(Benefit value, SetOptions? options) {
    return value.toJson();
  }
}