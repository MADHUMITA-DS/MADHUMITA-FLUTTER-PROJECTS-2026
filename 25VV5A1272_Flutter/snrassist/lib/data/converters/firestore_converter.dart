import 'package:cloud_firestore/cloud_firestore.dart';

/// Contract between our typed models and Firestore.
///
/// cloud_firestore no longer ships a `FirestoreDataConverter` class, so this
/// mirrors the `FromFirestore`/`ToFirestore` typedefs that
/// `CollectionReference.withConverter` and `DocumentReference.withConverter`
/// accept. Consume it like:
///
/// ```dart
/// final ref = firestore
///     .collection(FirestoreCollections.users)
///     .withConverter(
///       fromFirestore: const UserConverter().fromFirestore,
///       toFirestore: const UserConverter().toFirestore,
///     );
/// ```
abstract class FirestoreConverter<T> {
  T fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
    SnapshotOptions? options,
  );

  Map<String, Object?> toFirestore(
    T value,
    SetOptions? options,
  );
}