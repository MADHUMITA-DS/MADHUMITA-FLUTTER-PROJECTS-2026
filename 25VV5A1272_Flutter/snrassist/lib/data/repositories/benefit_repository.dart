import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/benefit.dart';
import '../converters/benefit_converter.dart';
import '../firestore_paths.dart';

/// Firestore access for the curated senior benefits directory.
class BenefitRepository {
  BenefitRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;
  static const _converter = BenefitConverter();

  /// Live stream of every benefit in the vault.
  Stream<List<Benefit>> watchAllBenefits() {
    final ref = _firestore
        .collection(FirestoreCollections.benefitsVault)
        .withConverter(
          fromFirestore: _converter.fromFirestore,
          toFirestore: _converter.toFirestore,
        );
    return ref.snapshots().map(
          (snap) => snap.docs.map((doc) => doc.data()).toList(),
        );
  }
}