import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/user.dart';
import 'firestore_converter.dart';

class UserConverter implements FirestoreConverter<User> {
  const UserConverter();

  @override
  User fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
    SnapshotOptions? options,
  ) {
    final data = snapshot.data() ?? const <String, dynamic>{};
    return User.fromJson({'uid': snapshot.id, ...data});
  }

  @override
  Map<String, Object?> toFirestore(User value, SetOptions? options) {
    return value.toJson();
  }
}