import 'package:flutter/foundation.dart';
import '../models/app_notification.dart';
import '../services/notification_service.dart';

class NotificationProvider extends ChangeNotifier {
  final NotificationService _notificationService;

  NotificationProvider({NotificationService? notificationService})
      : _notificationService = notificationService ?? NotificationService();

  List<AppNotification> get notifications => _notificationService.all;

  int get unreadCount => _notificationService.unreadCount;

  void markAsRead(String id) {
    _notificationService.markAsRead(id);
    notifyListeners();
  }

  void markAllRead() {
    _notificationService.markAllRead();
    notifyListeners();
  }
}