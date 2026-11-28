import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_notification.dart';
import '../models/app_user.dart';
import '../models/availability.dart';
import '../models/volunteer_profile.dart';
import '../services/auth_service.dart';
import '../services/chat_service.dart';
import '../services/database_store.dart';
import '../services/notification_service.dart';
import '../services/request_service.dart';
import '../services/user_service.dart';
import '../services/volunteer_service.dart';

class AppState extends ChangeNotifier {
  AppState._() {
    _store.addListener(_handleStoreChange);
  }

  static final AppState instance = AppState._();

  final DatabaseStore _store = DatabaseStore.instance;
  late final AuthService auth = AuthService(_store);
  late final UserService users = UserService(_store);
  late final VolunteerService volunteers = VolunteerService(_store);
  late final NotificationService notifications = NotificationService(_store);
  late final ChatService chats = ChatService(_store);
  late final RequestService requests = RequestService(
    _store,
    notifications: notifications,
    chatService: chats,
    userService: users,
    volunteerService: volunteers,
  );

  final _notificationController = StreamController<AppNotification>.broadcast();
  Stream<AppNotification> get onNewNotification =>
      _notificationController.stream;

  AppUser? get currentUser => auth.currentUser;
  String? get currentUserId => _store.currentUserId;
  bool get isLoggedIn => currentUser != null;

  ThemeMode _themeMode = ThemeMode.light;
  ThemeMode get themeMode => _themeMode;

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('vf.theme', mode.name);
    notifyListeners();
  }

  String? _lastNotice;
  DateTime? _lastNoticeAt;

  void _handleStoreChange() {
    _checkNewNotifications();
    notifyListeners();
  }

  void _checkNewNotifications() {
    final uid = currentUserId;
    if (uid == null) return;
    final list = _store.notifications[uid];
    if (list == null || list.isEmpty) return;
    if (list.isEmpty) return;
    final latest = list.last;
    final now = DateTime.now();
    final key = latest.id;
    if (key != _lastNotice &&
        (_lastNoticeAt == null ||
            now.difference(_lastNoticeAt!) > const Duration(seconds: 2))) {
      _lastNotice = key;
      _lastNoticeAt = now;
      _notificationController.add(latest);
    }
  }

  Future<void> init() async {
    _store.seed();
    final prefs = await SharedPreferences.getInstance();
    final savedTheme = prefs.getString('vf.theme');
    if (savedTheme == 'dark') {
      _themeMode = ThemeMode.dark;
    } else if (savedTheme == 'light') {
      _themeMode = ThemeMode.light;
    }
    await _store.restoreSession();
    notifyListeners();
  }

  Future<void> login({required String email, required String password}) async {
    await auth.login(email: email, password: password);
  }

  Future<void> logout() async {
    await auth.logout();
  }

  void disposeStreams() {
    _notificationController.close();
  }

  // ---------- Derived data ----------

  List<VolunteerProfile> allVolunteers() => volunteers.getAll();

  List<VolunteerProfile> searchVolunteers({
    String query = '',
    String? skill,
    String? location,
    bool availableOnly = true,
  }) {
    return volunteers.search(
      query: query,
      skill: skill,
      location: location,
      availableOnly: availableOnly,
    );
  }

  List<AvailabilityEntry> availabilityFor(String volunteerId) =>
      volunteers.availabilityFor(volunteerId);

  bool hasAvailability(String volunteerId) =>
      volunteers.hasAvailability(volunteerId);

  double totalAvailabilityHours(String volunteerId) =>
      volunteers.totalHours(volunteerId);

  VolunteerProfile? volunteerById(String volunteerId) =>
      volunteers.get(volunteerId);

  // ---------- Counter badges for the shell ----------

  int get unreadNotifications =>
      currentUserId == null ? 0 : notifications.unreadCount(currentUserId!);

  int get volunteerPendingCount {
    final uid = currentUserId;
    if (uid == null) return 0;
    return requests.requestsByVolunteer(uid, status: 'pending').length;
  }

  int get volunteerAcceptedCount {
    final uid = currentUserId;
    if (uid == null) return 0;
    return requests.requestsByVolunteer(uid, status: 'accepted').length;
  }

  int get requesterAcceptedCount {
    final uid = currentUserId;
    if (uid == null) return 0;
    return requests.requestsByRequester(uid, status: 'accepted').length;
  }

  int get chatCount {
    final uid = currentUserId;
    if (uid == null) return 0;
    return chats.chatsForUser(uid).length;
  }

  // For chat badge (simple approach: count chats)
  void markNotificationsRead() {
    final uid = currentUserId;
    if (uid != null) notifications.markAllRead(uid);
  }

  List<AppNotification> notificationsFor(String uid) =>
      notifications.forUser(uid);
}
