import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/geo_coordinate.dart';
import '../../models/user.dart';
import '../converters/user_converter.dart';
import '../firestore_paths.dart';

/// Firestore-backed persistence for `users` plus the pairing-code system
/// that links a senior to one or more caregivers.
class UserRepository {
  UserRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;
  static const _converter = UserConverter();

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection(FirestoreCollections.users);

  /// Creates (or merges) a full user profile document.
  Future<void> createUser(User user) {
    return _users.doc(user.uid).set(user.toJson(), SetOptions(merge: true));
  }

  Future<User?> fetchUser(String uid) async {
    final snapshot = await _users.doc(uid).withConverter(
          fromFirestore: _converter.fromFirestore,
          toFirestore: _converter.toFirestore,
        ).get();
    return snapshot.exists ? snapshot.data() : null;
  }

  Stream<User?> watchUser(String uid) {
    return _users
        .doc(uid)
        .withConverter(
          fromFirestore: _converter.fromFirestore,
          toFirestore: _converter.toFirestore,
        )
        .snapshots()
        .map((snapshot) => snapshot.data());
  }

  /// Watches the profiles of a set of users (e.g. a caregiver's linked
  /// seniors) by document id.
  Stream<List<User>> watchUsersIn(List<String> uids) {
    if (uids.isEmpty) return Stream.value(const []);
    final ref = _users
        .withConverter(
          fromFirestore: _converter.fromFirestore,
          toFirestore: _converter.toFirestore,
        )
        .where(FieldPath.documentId, whereIn: uids);
    return ref.snapshots().map(
          (snap) => snap.docs.map((doc) => doc.data()).toList(),
        );
  }

  /// Adds the other party's uid to [uid]'s linked list (idempotent).
  Future<void> addLinkedUid({
    required String uid,
    required String linkedUid,
  }) async {
    final doc = await _users.doc(uid).get();
    final current =
        (doc.data()?['linkedUids'] as List<dynamic>? ?? const [])
            .cast<String>();
    if (current.contains(linkedUid)) return;
    await _users.doc(uid).update({
      'linkedUids': [...current, linkedUid],
    });
  }

  /// Whether the senior wants daily medicine reminders on this device.
  Future<void> updateNotificationPrefs({
    required String uid,
    required bool remindersEnabled,
  }) {
    return _users.doc(uid).update({
      'notifications': {
        'remindersEnabled': remindersEnabled,
      },
    });
  }

  /// Patches only the live status fields (battery, location, sharing toggle)
  /// without overwriting the rest of the profile.
  Future<void> updateLiveStatus({
    required String uid,
    int? batteryLevel,
    bool? isLocationSharing,
    GeoCoordinate? lastLocation,
    DateTime? lastLocationTimestamp,
  }) {
    final data = <String, dynamic>{};
    if (batteryLevel != null) data['batteryLevel'] = batteryLevel;
    if (isLocationSharing != null) data['isLocationSharing'] = isLocationSharing;
    if (lastLocation != null) {
      data['lastLocation'] = {
        ...lastLocation.toJson(),
        'timestamp': lastLocationTimestamp == null
            ? null
            : Timestamp.fromDate(lastLocationTimestamp),
      };
      data['lastLocationTimestamp'] = lastLocationTimestamp == null
          ? null
          : Timestamp.fromDate(lastLocationTimestamp);
    }
    if (data.isEmpty) return Future.value();
    return _users.doc(uid).update(data);
  }
}