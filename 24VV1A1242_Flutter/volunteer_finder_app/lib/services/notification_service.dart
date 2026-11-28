import '../models/app_notification.dart';
import 'database_store.dart';

class NotificationService {
  final DatabaseStore _store;

  NotificationService(this._store);

  List<AppNotification> forUser(String uid) {
    final list = _store.notifications[uid] ?? const <AppNotification>[];
    final sorted = List<AppNotification>.of(list)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return sorted;
  }

  int unreadCount(String uid) {
    return forUser(uid).where((n) => !n.read).length;
  }

  void add({
    required String userId,
    required String title,
    required String body,
    required String type,
  }) {
    final notification = AppNotification(
      id: _store.newId(),
      userId: userId,
      title: title,
      body: body,
      type: type,
      createdAt: DateTime.now(),
    );
    _store.notifications.putIfAbsent(userId, () => []).add(notification);
    _store.refresh();
  }

  void markAllRead(String uid) {
    final list = _store.notifications[uid];
    if (list == null) return;
    for (var i = 0; i < list.length; i++) {
      if (!list[i].read) {
        list[i] = list[i].copyWith(read: true);
      }
    }
    _store.refresh();
  }

  void clear(String userId) {
    _store.notifications.remove(userId);
    _store.refresh();
  }
}