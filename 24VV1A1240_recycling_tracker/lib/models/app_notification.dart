import 'package:flutter/material.dart';

/// Small icon + colour helper so every notification looks the same.
enum NotificationType {
  request,
  assignment,
  verification,
  points,
  completed,
  info,
}

extension NotificationTypeInfo on NotificationType {
  String get label => switch (this) {
    NotificationType.request => 'Request',
    NotificationType.assignment => 'Assignment',
    NotificationType.verification => 'Verification',
    NotificationType.points => 'Points',
    NotificationType.completed => 'Completed',
    NotificationType.info => 'Info',
  };

  IconData get icon => switch (this) {
    NotificationType.request => Icons.assignment_outlined,
    NotificationType.assignment => Icons.local_shipping_outlined,
    NotificationType.verification => Icons.verified_outlined,
    NotificationType.points => Icons.stars_outlined,
    NotificationType.completed => Icons.check_circle_outline,
    NotificationType.info => Icons.info_outline,
  };

  Color get color => switch (this) {
    NotificationType.request => const Color(0xFF0288D1),
    NotificationType.assignment => const Color(0xFF7E57C2),
    NotificationType.verification => const Color(0xFF2E7D32),
    NotificationType.points => const Color(0xFFF9A825),
    NotificationType.completed => const Color(0xFF00897B),
    NotificationType.info => const Color(0xFF757575),
  };
}

/// A message shown on the Notifications screen.
///
/// The class is called [AppNotification] instead of `Notification` because
/// Flutter's material library already has a widget with that name.
class AppNotification {
  final String id;
  final String title;
  final String message;
  final NotificationType type;
  final DateTime createdAt;

  /// false when the user has not opened it yet - shown as a blue dot.
  bool isRead;

  AppNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    required this.createdAt,
    this.isRead = false,
  });

  AppNotification copyWith({bool? isRead}) {
    return AppNotification(
      id: id,
      title: title,
      message: message,
      type: type,
      createdAt: createdAt,
      isRead: isRead ?? this.isRead,
    );
  }
}
