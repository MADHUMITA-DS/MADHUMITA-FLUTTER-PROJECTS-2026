import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../data/firestore_paths.dart' show FirestoreCollections;

/// Top-level background message handler — must be a top-level function (or a
/// static method) so the FCM plugin can call it when the app is killed.
@pragma('vm:entry-point')
Future<void> onFcmBackgroundMessage(RemoteMessage message) async {
  // Background messages are handled by the OS notification tray automatically
  // on Android/iOS. We only log for debugging.
  debugPrint('[FCM background] ${message.messageId}');
}

/// Manages FCM token lifecycle, foreground message handling, and Firestore
/// token persistence. Must be initialized once at app start.
class FcmService {
  FcmService({FirebaseMessaging? messaging, FirebaseFirestore? firestore})
      : _messaging = messaging ?? FirebaseMessaging.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseMessaging _messaging;
  final FirebaseFirestore _firestore;

  /// Request notification permission (iOS / Android 13+), retrieve the initial
  /// FCM token and persist it to Firestore, then listen for token refreshes.
  Future<String?> initialize(String uid) async {
    // Permission (iOS always; Android 13+)
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    debugPrint('[FCM] permission status: ${settings.authorizationStatus}');

    // Retrieve token
    final token = await _messaging.getToken();
    debugPrint('[FCM] token: $token');
    if (token != null) await _saveToken(uid, token);

    // Refresh listener
    _messaging.onTokenRefresh.listen((t) => _saveToken(uid, t));

    // Foreground messages → display local notification
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

    // When a user taps a notification that opened the app
    FirebaseMessaging.onMessageOpenedApp.listen(_handleMessageOpenedApp);

    return token;
  }

  Future<void> _saveToken(String uid, String token) async {
    await _firestore.collection(FirestoreCollections.users).doc(uid).update({
      'fcmToken': token,
    });
  }

  void _handleForegroundMessage(RemoteMessage message) {
    final data = message.data;
    final title = data['title'] ?? message.notification?.title ?? 'SnrAssist';
    final body = data['body'] ?? message.notification?.body ?? '';
    final type = data['type'] ?? data['payload'];

    NotificationService.instance.showLocal(
      title: title,
      body: body,
      payload: type,
    );
  }

  void _handleMessageOpenedApp(RemoteMessage message) {
    // App launched from the tray — route once a profile is available.
    final type = message.data['type'] ?? message.data['payload'];
    if (type is String && type.isNotEmpty) {
      NotificationService.instance.pendingPayload = type;
    }
    debugPrint('[FCM] message opened app: ${message.data}');
  }
}

/// Local notification manager — channels, permission, show().
class NotificationService {
  NotificationService._();
  static final instance = NotificationService._();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  /// Payload of the last tapped notification, consumed by the app-level router
  /// the moment a signed-in user is available to steer navigation.
  String? pendingPayload;

  /// Underlying plugin, exposed so reminder scheduling can reuse it.
  FlutterLocalNotificationsPlugin get plugin => _plugin;

  /// Call once after Firebase.initializeApp in main.dart.
  Future<void> initialize() async {
    if (_initialized) return;

    // Android channel
    const androidSettings = AndroidInitializationSettings('@mipmap/launcher_icon');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: false, // we request via FCM service
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _plugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onTap,
    );

    // Create the Android notification channel
    await _createAndroidChannel();

    // Android 13+ requires a runtime permission before any notification
    // (including scheduled medicine reminders) can be shown.
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();

    _initialized = true;
  }

  Future<void> _createAndroidChannel() async {
    const alertsChannel = AndroidNotificationChannel(
      'snrassist_alerts',
      'SnrAssist Alerts',
      description: 'SOS, voice message, low battery and medicine alerts',
      importance: Importance.high,
      enableVibration: true,
      playSound: true,
    );
    const medsChannel = AndroidNotificationChannel(
      'snrassist_meds',
      'Medicine reminders',
      description: 'Daily reminders to take your medicines',
      importance: Importance.high,
      enableVibration: true,
      playSound: true,
    );
    final android = _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    await android?.createNotificationChannel(alertsChannel);
    await android?.createNotificationChannel(medsChannel);
  }

  /// Show a heads-up local notification (Android) / center notification (iOS).
  Future<void> showLocal({
    required String title,
    required String body,
    String? payload,
  }) async {
    if (!_initialized) await initialize();

    const androidDetails = AndroidNotificationDetails(
      'snrassist_alerts',
      'SnrAssist Alerts',
      channelDescription: 'SOS, voice message, low battery and medicine alerts',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/launcher_icon',
      color: Color(0xFFD32F2F),
      enableVibration: true,
      playSound: true,
    );
    const details = NotificationDetails(
      android: androidDetails,
      iOS: DarwinNotificationDetails(),
    );

    await _plugin.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      details,
      payload: payload,
    );
  }

  void _onTap(NotificationResponse response) {
    // Queued for the app router: navigation happens once a user is signed in.
    final payload = response.payload;
    if (payload is String && payload.isNotEmpty) {
      pendingPayload = payload;
    } else {
      pendingPayload = response.id.toString();
    }
    debugPrint('[NotificationService] tapped payload: $pendingPayload');
  }
}