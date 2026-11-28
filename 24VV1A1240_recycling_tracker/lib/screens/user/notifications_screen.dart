import 'package:flutter/material.dart';

import '../../services/app_scope.dart';
import '../../theme/app_theme.dart';
import '../../widgets/cards/notification_tile.dart';
import '../../widgets/common/animations.dart';
import '../../widgets/common/empty_state.dart';

/// Shows the dummy notifications (pickup updates, verifications, points...).
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final data = AppScope.watch(context);
    final notifications = data.notifications;
    final unread = data.unreadNotificationCount;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          if (unread > 0)
            TextButton.icon(
              onPressed: () => data.markAllNotificationsRead(),
              icon: const Icon(Icons.done_all, color: Colors.white, size: 18),
              label: const Text(
                'Read all',
                style: TextStyle(color: Colors.white),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: notifications.isEmpty
            ? const EmptyState(
                icon: Icons.notifications_none,
                title: 'No notifications',
                message:
                    'Updates about your pickups and points will appear '
                    'here.',
              )
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: AppTheme.softGreen,
                      borderRadius: BorderRadius.circular(AppTheme.smallRadius),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.mark_email_unread_outlined,
                          color: AppTheme.primaryGreen,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            unread > 0
                                ? 'You have $unread unread notification${unread == 1 ? '' : 's'}.'
                                : 'You are all caught up!',
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  for (var i = 0; i < notifications.length; i++)
                    FadeSlideIn(
                      key: ValueKey(notifications[i].id),
                      delay: AppMotion.staggerStep * (i > 8 ? 8 : i),
                      child: NotificationTile(
                        notification: notifications[i],
                        onTap: () =>
                            data.markNotificationRead(notifications[i].id),
                      ),
                    ),
                  const SizedBox(height: 8),
                ],
              ),
      ),
    );
  }
}
