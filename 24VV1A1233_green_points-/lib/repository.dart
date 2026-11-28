import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import 'models.dart';

class AppRepository extends ChangeNotifier {
  AppRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
    FirebaseFunctions? functions,
  }) : _auth = auth ?? FirebaseAuth.instance,
       _firestore = firestore ?? FirebaseFirestore.instance,
       _storage = storage ?? FirebaseStorage.instance,
       _functions = functions ?? FirebaseFunctions.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;
  final FirebaseFunctions _functions;
  StreamSubscription<User?>? _authSubscription;
  final List<StreamSubscription<dynamic>> _userSubscriptions = [];
  bool _initialized = false;
  bool _isLoadingProfile = false;
  bool _usesSampleCatalog = false;
  String? _loadError;
  AppUser? _currentUser;
  final List<AppActivity> _activities = [];
  final List<Reward> _rewards = [];
  final List<ActivitySubmission> _submissions = [];
  final List<Redemption> _redemptions = [];
  final List<TransactionItem> _transactions = [];

  bool get initialized => _initialized;
  bool get isLoadingProfile => _isLoadingProfile;
  bool get usesSampleCatalog => _usesSampleCatalog;
  String? get loadError => _loadError;
  AppUser? get currentUser => _currentUser;
  List<AppActivity> get activities => List.unmodifiable(_activities);
  List<Reward> get rewards => List.unmodifiable(_rewards);
  List<ActivitySubmission> get submissions => List.unmodifiable(_submissions);
  List<Redemption> get redemptions => List.unmodifiable(_redemptions);
  List<NotificationItem> get notifications => const [];
  List<Challenge> get challenges => const [];
  List<Achievement> get achievements => const [];
  List<LeaderboardEntry> get leaderboard => const [];
  List<TransactionItem> get transactions => List.unmodifiable(_transactions);

  static bool isValidEmail(String email) {
    return RegExp(r'^[\w-.]+@([\w-]+\.)+[\w-]{2,}$').hasMatch(email.trim());
  }

  Future<void> initialize() async {
    if (_initialized || _authSubscription != null) return;
    final firstEvent = Completer<void>();
    _authSubscription = _auth.authStateChanges().listen(
      (user) async {
        await _handleAuthState(user);
        if (!firstEvent.isCompleted) firstEvent.complete();
      },
      onError: (Object error) {
        _loadError = 'Unable to restore your sign-in session: $error';
        _initialized = true;
        notifyListeners();
        if (!firstEvent.isCompleted) firstEvent.complete();
      },
    );
    await firstEvent.future;
    if (_loadError == null) {
      try {
        await _loadCatalog();
      } catch (error) {
        _loadError = 'Unable to load the activity and reward catalogue: $error';
      }
      notifyListeners();
    }
  }

  Future<void> _handleAuthState(User? firebaseUser) async {
    await _cancelUserSubscriptions();
    _currentUser = null;
    _submissions.clear();
    _redemptions.clear();
    _transactions.clear();
    _loadError = null;

    if (firebaseUser == null) {
      _isLoadingProfile = false;
      _initialized = true;
      notifyListeners();
      return;
    }

    _isLoadingProfile = true;
    notifyListeners();
    try {
      final profileRef = _firestore.collection('users').doc(firebaseUser.uid);
      await _firestore.runTransaction((transaction) async {
        final profile = await transaction.get(profileRef);
        if (!profile.exists) {
          transaction.set(profileRef, {
            'uid': firebaseUser.uid,
            'fullName': firebaseUser.displayName?.trim().isNotEmpty == true
                ? firebaseUser.displayName!.trim()
                : 'Green Points member',
            'email': firebaseUser.email ?? '',
            'photoUrl': firebaseUser.photoURL ?? '',
            'availablePoints': 0,
            'lifetimePoints': 0,
            'totalPointsSpent': 0,
            'level': 1,
            'achievements': <String>[],
            'createdAt': FieldValue.serverTimestamp(),
          });
        }
      });
      final profile = await profileRef.get();
      _currentUser = _userFromDocument(firebaseUser, profile.data()!);
      _listenToUserData(firebaseUser.uid);
    } catch (error) {
      _loadError = 'Unable to load your account profile: $error';
    } finally {
      _isLoadingProfile = false;
      _initialized = true;
      notifyListeners();
    }
  }

  AppUser _userFromDocument(User authUser, Map<String, dynamic> data) {
    final createdAt = data['createdAt'];
    return AppUser(
      uid: authUser.uid,
      fullName: data['fullName'] as String? ?? '',
      email: authUser.email ?? data['email'] as String? ?? '',
      photoUrl: data['photoUrl'] as String? ?? authUser.photoURL ?? '',
      createdAt: createdAt is Timestamp ? createdAt.toDate() : DateTime.now(),
      availablePoints: data['availablePoints'] as int? ?? 0,
      lifetimePoints: data['lifetimePoints'] as int? ?? 0,
      totalPointsSpent: data['totalPointsSpent'] as int? ?? 0,
      level: data['level'] as int? ?? 1,
      isAdmin: false,
      achievements: List<String>.from(data['achievements'] as List? ?? []),
    );
  }

  void _listenToUserData(String uid) {
    final userRef = _firestore.collection('users').doc(uid);
    _userSubscriptions.add(
      userRef
          .collection('submissions')
          .orderBy('createdAt', descending: true)
          .snapshots()
          .listen(
            (snapshot) {
              _submissions
                ..clear()
                ..addAll(snapshot.docs.map(_submissionFromDocument));
              notifyListeners();
            },
            onError: (Object error) =>
                _setLoadError('Unable to load your activity history: $error'),
          ),
    );
    _userSubscriptions.add(
      userRef
          .collection('redemptions')
          .orderBy('createdAt', descending: true)
          .snapshots()
          .listen(
            (snapshot) {
              _redemptions
                ..clear()
                ..addAll(snapshot.docs.map(_redemptionFromDocument));
              notifyListeners();
            },
            onError: (Object error) =>
                _setLoadError('Unable to load your reward history: $error'),
          ),
    );
    _userSubscriptions.add(
      userRef
          .collection('transactions')
          .orderBy('createdAt', descending: true)
          .snapshots()
          .listen(
            (snapshot) {
              _transactions
                ..clear()
                ..addAll(snapshot.docs.map(_transactionFromDocument));
              notifyListeners();
            },
            onError: (Object error) =>
                _setLoadError('Unable to load your points history: $error'),
          ),
    );
    _userSubscriptions.add(
      userRef.snapshots().listen(
        (snapshot) {
          final authUser = _auth.currentUser;
          final data = snapshot.data();
          if (authUser != null &&
              authUser.uid == uid &&
              data != null &&
              snapshot.exists) {
            _currentUser = _userFromDocument(authUser, data);
            notifyListeners();
          }
        },
        onError: (Object error) =>
            _setLoadError('Unable to refresh your profile: $error'),
      ),
    );
  }

  ActivitySubmission _submissionFromDocument(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();
    final date = data['date'];
    final createdAt = data['createdAt'];
    return ActivitySubmission(
      id: document.id,
      activityId: data['activityId'] as String? ?? '',
      userId: _auth.currentUser?.uid ?? '',
      activityTitle: data['activityTitle'] as String? ?? 'Eco activity',
      date: date is Timestamp
          ? date.toDate()
          : createdAt is Timestamp
          ? createdAt.toDate()
          : DateTime.now(),
      description: data['description'] as String? ?? '',
      status: data['status'] as String? ?? 'Pending',
      photoUrl: data['evidenceUrl'] as String?,
      adminFeedback: data['adminFeedback'] as String?,
    );
  }

  Redemption _redemptionFromDocument(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();
    final createdAt = data['createdAt'];
    return Redemption(
      id: document.id,
      rewardId: data['rewardId'] as String? ?? '',
      rewardName: data['rewardName'] as String? ?? 'Reward',
      points: data['points'] as int? ?? 0,
      date: createdAt is Timestamp ? createdAt.toDate() : DateTime.now(),
      status: data['status'] as String? ?? 'Processing',
      couponCode: data['couponCode'] as String?,
    );
  }

  TransactionItem _transactionFromDocument(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();
    final createdAt = data['createdAt'];
    return TransactionItem(
      id: document.id,
      type: data['type'] as String? ?? 'Points',
      amount: data['amount'] as int? ?? 0,
      details: data['details'] as String? ?? '',
      date: createdAt is Timestamp
          ? createdAt.toDate().toLocal().toString().substring(0, 16)
          : '',
      status: data['status'] as String? ?? '',
    );
  }

  Future<void> _loadCatalog() async {
    final activitySnapshot = await _firestore.collection('activities').get();
    final rewardSnapshot = await _firestore.collection('rewards').get();
    _activities
      ..clear()
      ..addAll(
        activitySnapshot.docs.map((doc) {
          final data = doc.data();
          return AppActivity(
            id: doc.id,
            title: data['title'] as String? ?? doc.id,
            category: data['category'] as String? ?? 'Other',
            description: data['description'] as String? ?? '',
            points: data['points'] as int? ?? 0,
            verification: data['verification'] as String? ?? '',
            icon: data['icon'] as String? ?? '🌿',
            timeEstimate: data['timeEstimate'] as String? ?? '',
            isSelfReportAllowed: data['isSelfReportAllowed'] as bool? ?? false,
            dailyLimit: data['dailyLimit'] as int? ?? 1,
          );
        }),
      );
    _rewards
      ..clear()
      ..addAll(
        rewardSnapshot.docs.map((doc) {
          final data = doc.data();
          return Reward(
            id: doc.id,
            name: data['name'] as String? ?? doc.id,
            description: data['description'] as String? ?? '',
            points: data['points'] as int? ?? 0,
            category: data['category'] as String? ?? 'Other',
            isAvailable: data['isAvailable'] as bool? ?? false,
            stock: data['stock'] as int? ?? 0,
            image: data['image'] as String? ?? '🎁',
          );
        }),
      );
    _usesSampleCatalog = _activities.isEmpty || _rewards.isEmpty;
    if (_activities.isEmpty) _activities.addAll(_sampleActivities);
    if (_rewards.isEmpty) _rewards.addAll(_sampleRewards);
  }

  Future<void> signIn({required String email, required String password}) async {
    await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<void> registerUser({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await credential.user?.updateDisplayName(fullName.trim());
    await credential.user?.reload();
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError(
        'Account creation succeeded but no user session exists.',
      );
    }
    await _createInitialProfile(user, fullName.trim());
  }

  Future<void> _createInitialProfile(User user, String fullName) async {
    final profile = _firestore.collection('users').doc(user.uid);
    await _firestore.runTransaction((transaction) async {
      final existing = await transaction.get(profile);
      if (existing.exists) return;
      transaction.set(profile, {
        'uid': user.uid,
        'fullName': fullName,
        'email': user.email ?? '',
        'photoUrl': '',
        'availablePoints': 0,
        'lifetimePoints': 0,
        'totalPointsSpent': 0,
        'level': 1,
        'achievements': <String>[],
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> requestPasswordReset(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  Future<void> signOut() => _auth.signOut();

  Future<void> submitActivity({
    required String activityId,
    required String description,
    required String date,
    XFile? evidence,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Sign in to submit an activity.');
    final activity = _activities.firstWhere((entry) => entry.id == activityId);
    String? evidenceUrl;
    if (evidence != null) {
      final evidenceRef = _storage.ref().child(
        'users/${user.uid}/activity-evidence/${DateTime.now().microsecondsSinceEpoch}',
      );
      final bytes = await evidence.readAsBytes();
      final result = await evidenceRef.putData(
        bytes,
        SettableMetadata(contentType: evidence.mimeType ?? 'image/jpeg'),
      );
      evidenceUrl = await result.ref.getDownloadURL();
    }
    await _firestore
        .collection('users')
        .doc(user.uid)
        .collection('submissions')
        .add({
          'activityId': activity.id,
          'activityTitle': activity.title,
          'date': Timestamp.fromDate(DateTime.tryParse(date) ?? DateTime.now()),
          'description': description.trim(),
          'evidenceUrl': evidenceUrl,
          'status': 'Pending',
          'adminFeedback': null,
          'createdAt': FieldValue.serverTimestamp(),
        });
  }

  Future<void> redeemReward(String rewardId) async {
    if (_auth.currentUser == null) {
      throw StateError('Sign in to redeem a reward.');
    }
    await _functions.httpsCallable('redeemReward').call({'rewardId': rewardId});
  }

  Future<void> updateProfile({String? fullName, String? photoUrl}) async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Sign in to update your profile.');
    final changes = <String, Object>{};
    if (fullName != null) changes['fullName'] = fullName.trim();
    if (photoUrl != null) changes['photoUrl'] = photoUrl;
    if (changes.isNotEmpty) {
      await _firestore.collection('users').doc(user.uid).update(changes);
    }
  }

  void _setLoadError(String message) {
    _loadError = message;
    notifyListeners();
  }

  Future<void> _cancelUserSubscriptions() async {
    for (final subscription in _userSubscriptions) {
      await subscription.cancel();
    }
    _userSubscriptions.clear();
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    for (final subscription in _userSubscriptions) {
      subscription.cancel();
    }
    super.dispose();
  }
}

const _sampleActivities = <AppActivity>[
  AppActivity(
    id: 'recycle-plastic',
    title: 'Recycle eligible plastic or paper',
    category: 'Recycling',
    description:
        'Sort and recycle eligible materials at a certified collection point.',
    points: 10,
    verification: 'Photo of sorted waste and collection receipt or verified drop-off confirmation.',
    icon: '♻️',
    timeEstimate: '20 minutes',
    isSelfReportAllowed: true,
    dailyLimit: 2,
  ),
  AppActivity(
    id: 'reusable-bottle',
    title: 'Use a reusable bottle',
    category: 'Reusable Products',
    description: 'Carry and reuse a refillable bottle during the day.',
    points: 5,
    verification: 'Self-reported action with a date and short description.',
    icon: '💧',
    timeEstimate: '5 minutes',
    isSelfReportAllowed: true,
    dailyLimit: 3,
  ),
  AppActivity(
    id: 'bike-commute',
    title: 'Travel by bicycle instead of a motor vehicle',
    category: 'Sustainable Transportation',
    description: 'Complete a bicycle trip instead of driving for one leg of your commute.',
    points: 15,
    verification: 'Trip evidence or route screenshot with date and distance if available.',
    icon: '🚲',
    timeEstimate: '30 minutes',
    isSelfReportAllowed: false,
    dailyLimit: 1,
  ),
  AppActivity(
    id: 'tree-plant',
    title: 'Plant and document a tree',
    category: 'Tree Planting and Plant Care',
    description: 'Plant a seedling and document its location and care routine.',
    points: 25,
    verification:
        'Photo of the planted tree and geotag or brief project record.',
    icon: '🌳',
    timeEstimate: '35 minutes',
    isSelfReportAllowed: false,
    dailyLimit: 1,
  ),
];

const _sampleRewards = <Reward>[
  Reward(
    id: 'reusable-bag',
    name: 'Reusable Shopping Bag',
    description: 'A durable reusable shopping bag for daily errands.',
    points: 40,
    category: 'Lifestyle',
    isAvailable: true,
    stock: 12,
    image: '👜',
  ),
  Reward(
    id: 'water-bottle',
    name: 'Eco Water Bottle',
    description: 'A BPA-free insulated bottle that helps reduce waste.',
    points: 55,
    category: 'Lifestyle',
    isAvailable: true,
    stock: 10,
    image: '🍼',
  ),
  Reward(
    id: 'plant-kit',
    name: 'Plant or Seed Kit',
    description: 'A beginner-friendly home gardening kit.',
    points: 75,
    category: 'Gardening',
    isAvailable: true,
    stock: 7,
    image: '🌱',
  ),
];
