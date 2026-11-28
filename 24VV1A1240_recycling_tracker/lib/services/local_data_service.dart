import 'package:flutter/foundation.dart';

import '../data/dummy_data.dart';
import '../models/app_notification.dart';
import '../models/pickup_request.dart';
import '../models/recycling_area.dart';
import '../models/recycling_bus.dart';
import '../models/user.dart';
import '../models/waste_record.dart';
import 'auth_service.dart';

/// Holds every piece of data of the app **in memory**.
///
/// There is no database and no API. The lists below are filled with the
/// sample data from `data/dummy_data.dart` when the app starts and they are
/// updated while the app is running. When the app is closed the sample data
/// is loaded again.
///
/// [notifyListeners] is called after every change so that all screens rebuild
/// themselves. This is the simplest way to share one data source between many
/// screens without adding a package.
class LocalDataService extends ChangeNotifier {
  LocalDataService() {
    _loadSampleData();
  }

  final List<User> users = [];
  final List<WasteRecord> wasteRecords = [];
  final List<PickupRequest> pickupRequests = [];
  final List<RecyclingArea> areas = [];
  final List<RecyclingBus> buses = [];
  final List<AppNotification> notifications = [];

  User? _currentUser;

  /// The user that is logged in at the moment (null when logged out).
  User? get currentUser => _currentUser;

  bool get isLoggedIn => _currentUser != null;

  bool get isAdmin => _currentUser?.isAdmin ?? false;

  /// Safe access to a user object, even before logging in.
  /// The demo user is used as a fallback so screens never crash.
  User get activeUser =>
      _currentUser ??
      users.firstWhere((u) => u.id == 'u1', orElse: () => users.first);

  /// Fills all lists with the dummy data plus the accounts that were
  /// created earlier through the sign up screen.
  void _loadSampleData() {
    users
      ..clear()
      ..addAll(DummyData.users());
    wasteRecords
      ..clear()
      ..addAll(DummyData.wasteRecords());
    pickupRequests
      ..clear()
      ..addAll(DummyData.pickupRequests());
    areas
      ..clear()
      ..addAll(DummyData.areas());
    buses
      ..clear()
      ..addAll(DummyData.buses());
    notifications
      ..clear()
      ..addAll(DummyData.notifications());
    // Accounts made with the sign up form are remembered on the device
    // (this is a simple local storage, not a database).
    for (final account in AuthService.loadSavedAccounts()) {
      if (!users.any((u) => u.email == account.email)) {
        users.add(account);
      }
    }
  }

  // ======================================================================
  //  Authentication (dummy, no server)
  // ======================================================================

  /// Returns null when the login works, otherwise an error message.
  String? login({required String email, required String password}) {
    final user = _userByEmail(email);
    if (user == null) return 'No account found with this email.';
    if (user.password != password) {
      return 'Incorrect password. Please try again.';
    }
    if (!user.isActive) {
      return 'This account has been deactivated by the admin.';
    }

    _currentUser = user;
    notifyListeners();
    return null;
  }

  /// Creates a new local account. Returns null on success.
  String? register({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    required String address,
    required String area,
  }) {
    final emailLower = email.trim().toLowerCase();
    if (users.any((u) => u.email.toLowerCase() == emailLower)) {
      return 'An account with this email already exists.';
    }

    final user = User(
      id: _nextId('u', users),
      fullName: fullName.trim(),
      email: emailLower,
      phone: phone.trim(),
      address: address.trim(),
      area: area,
      password: password,
    );
    users.add(user);
    AuthService.saveAccount(user);
    notifyListeners();
    return null;
  }

  void logout() {
    _currentUser = null;
    notifyListeners();
  }

  /// Changes the password of the logged in user. Returns an error message or
  /// null when the password was changed.
  String? changePassword({
    required String currentPassword,
    required String newPassword,
  }) {
    final user = _currentUser;
    if (user == null) return 'You are not logged in.';
    if (user.password != currentPassword) {
      return 'Your current password is not correct.';
    }
    user.password = newPassword;
    AuthService.saveAccount(user);
    notifyListeners();
    return null;
  }

  /// Saves the editable fields of the profile.
  void updateProfile({
    required String fullName,
    required String phone,
    required String address,
    required String area,
  }) {
    final user = _currentUser;
    if (user == null) return;
    user
      ..fullName = fullName.trim()
      ..phone = phone.trim()
      ..address = address.trim()
      ..area = area;
    notifyListeners();
  }

  // ======================================================================
  //  User actions
  // ======================================================================

  List<WasteRecord> recordsForUser(String userId) =>
      wasteRecords.where((r) => r.userId == userId).toList()
        ..sort((a, b) => b.date.compareTo(a.date));

  List<PickupRequest> requestsForUser(String userId) =>
      pickupRequests.where((r) => r.userId == userId).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  /// Adds a waste record to the in-memory list and immediately adds the
  /// points to the user. Nothing is stored permanently.
  WasteRecord addWasteRecord({
    required WasteCategory category,
    required double weightKg,
    required String description,
    required DateTime date,
    String? photoName,
  }) {
    final user = activeUser;
    final points = WasteRecord.calculatePoints(category, weightKg);
    final record = WasteRecord(
      id: _nextId('WR', wasteRecords),
      userId: user.id,
      userName: user.fullName,
      area: user.area,
      category: category,
      weightKg: weightKg,
      description: description.trim(),
      date: date,
      photoName: photoName,
      status: VerificationStatus.pending,
      pointsEarned: points,
    );

    wasteRecords.add(record);
    // Points and total weight are updated locally, straight away.
    user
      ..points += points
      ..totalWasteKg += weightKg;
    _addAreaWeight(user.area, weightKg);

    addNotification(
      title: 'Waste added successfully',
      message:
          '${category.label} of ${weightKg.toStringAsFixed(1)} kg recorded. You earned $points points.',
      type: NotificationType.verification,
    );
    notifyListeners();
    return record;
  }

  /// Creates a new pickup request with the status [PickupStatus.pending].
  PickupRequest addPickupRequest({
    required WasteCategory category,
    required double weightKg,
    required String address,
    required String area,
    required DateTime pickupDate,
    required String pickupTime,
    required String instructions,
  }) {
    final user = activeUser;
    final request = PickupRequest(
      id: _nextId('PK', pickupRequests),
      userId: user.id,
      userName: user.fullName,
      category: category,
      weightKg: weightKg,
      address: address.trim(),
      area: area,
      pickupDate: pickupDate,
      pickupTime: pickupTime,
      instructions: instructions.trim(),
      status: PickupStatus.pending,
      createdAt: DateTime.now(),
    );

    pickupRequests.add(request);
    user.pickupCount += 1;
    addNotification(
      title: 'Pickup request submitted',
      message:
          'Request ${request.id} for ${weightKg.toStringAsFixed(1)} kg ${category.label.toLowerCase()} was submitted.',
      type: NotificationType.request,
    );
    notifyListeners();
    return request;
  }

  // ======================================================================
  //  Admin actions
  // ======================================================================

  /// Changes the status of a pickup request (local state only).
  void updateRequestStatus(
    String requestId,
    PickupStatus status, {
    String? busNumber,
  }) {
    PickupRequest? request;
    for (final item in pickupRequests) {
      if (item.id == requestId) request = item;
    }
    if (request == null) return;

    request
      ..status = status
      ..busNumber = busNumber ?? request.busNumber;

    addNotification(
      title: 'Pickup ${status.label.toLowerCase()}',
      message: 'Request ${request.id} is now ${status.label.toLowerCase()}.',
      type: status == PickupStatus.completed
          ? NotificationType.completed
          : NotificationType.assignment,
    );
    notifyListeners();
  }

  /// Verifies or rejects a waste record. Rejecting takes the points back.
  void updateVerification(String recordId, VerificationStatus status) {
    WasteRecord? record;
    for (final item in wasteRecords) {
      if (item.id == recordId) record = item;
    }
    if (record == null || record.status == status) return;

    final owner = _userById(record.userId);
    final wasPendingOrVerified = record.status != VerificationStatus.rejected;

    record.status = status;
    if (status == VerificationStatus.rejected) {
      if (wasPendingOrVerified && owner != null) {
        owner.points = (owner.points - record.pointsEarned).clamp(0, 1 << 30);
      }
      record.pointsEarned = 0;
    } else if (owner != null && record.pointsEarned > 0) {
      // A rejected record that is verified again gives the points back.
      if (!wasPendingOrVerified) {
        owner.points += WasteRecord.calculatePoints(
          record.category,
          record.weightKg,
        );
        record.pointsEarned = WasteRecord.calculatePoints(
          record.category,
          record.weightKg,
        );
      }
    }

    addNotification(
      title: status == VerificationStatus.verified
          ? 'Waste verified'
          : 'Waste rejected',
      message: status == VerificationStatus.verified
          ? '${record.category.label} of ${record.weightKg.toStringAsFixed(1)} kg was verified.'
          : '${record.category.label} of ${record.weightKg.toStringAsFixed(1)} kg was rejected by the admin.',
      type: NotificationType.verification,
    );
    notifyListeners();
  }

  void setUserActive(String userId, bool isActive) {
    final user = _userById(userId);
    if (user == null) return;
    user.isActive = isActive;
    notifyListeners();
  }

  void addArea({
    required String name,
    required int population,
    required int households,
    required int activeUsers,
    required double totalWasteGeneratedKg,
    required double totalWasteRecycledKg,
  }) {
    areas.add(
      RecyclingArea(
        id: _nextId('ar', areas),
        name: name.trim(),
        population: population,
        households: households,
        activeUsers: activeUsers,
        totalWasteGeneratedKg: totalWasteGeneratedKg,
        totalWasteRecycledKg: totalWasteRecycledKg,
      ),
    );
    notifyListeners();
  }

  void addBus({
    required String busNumber,
    required String driverName,
    required String area,
    required double capacityKg,
    required BusStatus status,
  }) {
    final now = DateTime.now();
    buses.add(
      RecyclingBus(
        id: _nextId('b', buses),
        busNumber: busNumber.trim(),
        driverName: driverName.trim(),
        area: area,
        capacityKg: capacityKg,
        currentLoadKg: 0,
        status: status,
        nextPickup: DateTime(
          now.year,
          now.month,
          now.day,
        ).add(const Duration(days: 1, hours: 10)),
      ),
    );
    notifyListeners();
  }

  void updateBus(
    String busId, {
    String? busNumber,
    String? driverName,
    String? area,
    double? capacityKg,
    BusStatus? status,
  }) {
    final bus = _busById(busId);
    if (bus == null) return;
    bus
      ..busNumber = busNumber?.trim() ?? bus.busNumber
      ..driverName = driverName?.trim() ?? bus.driverName
      ..area = area ?? bus.area
      ..capacityKg = capacityKg ?? bus.capacityKg
      ..status = status ?? bus.status;
    notifyListeners();
  }

  // ======================================================================
  //  Notifications
  // ======================================================================

  void addNotification({
    required String title,
    required String message,
    required NotificationType type,
  }) {
    notifications.insert(
      0,
      AppNotification(
        id: _nextId('n', notifications),
        title: title,
        message: message,
        type: type,
        createdAt: DateTime.now(),
      ),
    );
  }

  void markAllNotificationsRead() {
    for (final item in notifications) {
      item.isRead = true;
    }
    notifyListeners();
  }

  void markNotificationRead(String id) {
    for (final item in notifications) {
      if (item.id == id) item.isRead = true;
    }
    notifyListeners();
  }

  int get unreadNotificationCount =>
      notifications.where((n) => !n.isRead).length;

  // ======================================================================
  //  Statistics used by the dashboards and the reports screen
  // ======================================================================

  List<User> get normalUsers => users.where((u) => !u.isAdmin).toList();

  int get totalUserCount => normalUsers.length;

  double get totalWasteCollectedKg =>
      wasteRecords.fold(0.0, (sum, item) => sum + item.weightKg);

  double get userTotalWasteKg => activeUser.totalWasteKg;

  int get pendingRequestCount =>
      pickupRequests.where((r) => r.status == PickupStatus.pending).length;

  int get activeUserPendingRequestCount => requestsForUser(
    activeUser.id,
  ).where((r) => r.status == PickupStatus.pending).length;

  int get completedPickupCount =>
      pickupRequests.where((r) => r.status == PickupStatus.completed).length;

  int get totalPickupRequestCount => pickupRequests.length;

  int get totalAreaCount => areas.length;

  int get totalBusCount => buses.length;

  /// Recycling rate of the whole city (weighted by the area totals).
  double get overallRecyclingRate {
    final generated = areas.fold(
      0.0,
      (sum, area) => sum + area.totalWasteGeneratedKg,
    );
    final recycled = areas.fold(
      0.0,
      (sum, area) => sum + area.totalWasteRecycledKg,
    );
    if (generated <= 0) return 0;
    return (recycled / generated) * 100;
  }

  /// Kilograms collected per waste category (used by the reports screen).
  Map<WasteCategory, double> get weightByCategory {
    final map = <WasteCategory, double>{};
    for (final category in WasteCategory.values) {
      map[category] = 0;
    }
    for (final record in wasteRecords) {
      map[record.category] = (map[record.category] ?? 0) + record.weightKg;
    }
    return map;
  }

  RecyclingArea? areaByName(String name) {
    for (final area in areas) {
      if (area.name.toLowerCase() == name.toLowerCase()) return area;
    }
    return null;
  }

  List<String> get areaNames => areas.map((a) => a.name).toList();

  User? _userById(String id) {
    for (final user in users) {
      if (user.id == id) return user;
    }
    return null;
  }

  User? _userByEmail(String email) {
    final emailLower = email.trim().toLowerCase();
    for (final user in users) {
      if (user.email.toLowerCase() == emailLower) return user;
    }
    return null;
  }

  RecyclingBus? _busById(String id) {
    for (final bus in buses) {
      if (bus.id == id) return bus;
    }
    return null;
  }

  // ======================================================================
  //  Small helpers
  // ======================================================================

  /// Builds a new id such as WR-2007 from the current list.
  String _nextId(String prefix, List<dynamic> list) {
    var number = 1000 + list.length;
    while (list.any((item) => item.id == '$prefix-$number')) {
      number++;
    }
    return '$prefix-$number';
  }

  /// Adds recycled weight to the matching area statistics (local only).
  void _addAreaWeight(String areaName, double weightKg) {
    final area = areaByName(areaName);
    if (area == null) return;
    area
      ..totalWasteGeneratedKg += weightKg
      ..totalWasteRecycledKg += weightKg;
  }
}
