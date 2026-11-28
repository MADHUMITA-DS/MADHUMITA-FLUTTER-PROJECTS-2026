import '../models/app_notification.dart';

class NotificationService {
  final List<AppNotification> _notifications = List.of(_seedNotifications());

  static List<AppNotification> _seedNotifications() {
    final now = DateTime.now();
    return [
      AppNotification(
        id: 'n1',
        title: 'Parking reminder',
        body:
            'Your booking at Central Mall Parking starts in 1 hour. Don\'t forget to check in.',
        type: NotificationType.reminder,
        timestamp: now.subtract(const Duration(hours: 2)),
        isRead: false,
      ),
      AppNotification(
        id: 'n2',
        title: 'Welcome to Smart Parking',
        body:
            'Get AI-powered parking recommendations and book slots in seconds.',
        type: NotificationType.ai,
        timestamp: now.subtract(const Duration(days: 1)),
        isRead: true,
      ),
    ];
  }

  List<AppNotification> get all {
    final list = List.of(_notifications)
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return list;
  }

  int get unreadCount => _notifications.where((n) => !n.isRead).length;

  void add({
    required String title,
    required String body,
    required NotificationType type,
  }) {
    final notification = AppNotification(
      id: 'n${DateTime.now().microsecondsSinceEpoch}',
      title: title,
      body: body,
      type: type,
      timestamp: DateTime.now(),
    );
    _notifications.add(notification);
  }

  void markAsRead(String id) {
    final index = _notifications.indexWhere((n) => n.id == id);
    if (index != -1) {
      _notifications[index] = _notifications[index].copyWith(isRead: true);
    }
  }

  void markAllRead() {
    for (var i = 0; i < _notifications.length; i++) {
      _notifications[i] = _notifications[i].copyWith(isRead: true);
    }
  }
}