import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/notification_provider.dart';
import '../../models/app_notification.dart';
import '../../utils/constants.dart';
import '../../utils/formatters.dart';
import '../../widgets/empty_state.dart';

class NotificationsTab extends StatelessWidget {
  const NotificationsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final notificationProvider = context.watch<NotificationProvider>();
    final notifications = notificationProvider.notifications;

    return SafeArea(
      child: Column(
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppNumbers.paddingMedium,
              AppNumbers.paddingMedium,
              AppNumbers.paddingSmall,
              AppNumbers.paddingSmall,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    AppStrings.notifications,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (notificationProvider.unreadCount > 0)
                  TextButton(
                    onPressed: notificationProvider.markAllRead,
                    child: const Text('Mark all read'),
                  ),
              ],
            ),
          ),

          if (notifications.isEmpty)
            const Expanded(
              child: EmptyState(
                icon: Icons.notifications_none,
                title: AppStrings.noNotifications,
                subtitle:
                    'Notifications about your bookings, payments and parking reminders appear here.',
              ),
            )
          else
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.only(bottom: 24),
                itemCount: notifications.length,
                itemBuilder: (context, index) {
                  final notification = notifications[index];
                  return _NotificationTile(notification: notification);
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  final AppNotification notification;

  const _NotificationTile({required this.notification});

  @override
  Widget build(BuildContext context) {
    final visual = _visual(notification.type);

    return Card(
      child: ListTile(
        onTap: () =>
            context.read<NotificationProvider>().markAsRead(notification.id),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: visual.color.withAlpha(18),
            borderRadius: BorderRadius.circular(AppNumbers.radiusSmall),
          ),
          child: Icon(visual.icon, color: visual.color),
        ),
        title: Text(
          notification.title,
          style: TextStyle(
            fontSize: 15,
            fontWeight:
                notification.isRead ? FontWeight.w500 : FontWeight.bold,
            color: notification.isRead
                ? AppColors.textSecondary
                : Theme.of(context).colorScheme.onSurface,
          ),
        ),
        subtitle: Text(
          notification.body,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.textSecondary,
          ),
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              _timeAgo(notification.timestamp),
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textHint,
              ),
            ),
            const SizedBox(height: 6),
            if (!notification.isRead)
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
              )
            else
              const SizedBox(height: 8),
          ],
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppNumbers.paddingMedium,
          vertical: 6,
        ),
      ),
    );
  }

  ({IconData icon, Color color}) _visual(NotificationType type) {
    switch (type) {
      case NotificationType.booking:
        return (
          icon: Icons.bookmark_added_outlined,
          color: AppColors.primary,
        );
      case NotificationType.payment:
        return (icon: Icons.payments_outlined, color: AppColors.success);
      case NotificationType.reminder:
        return (icon: Icons.alarm_rounded, color: AppColors.warning);
      case NotificationType.expiry:
        return (icon: Icons.timer_off_outlined, color: AppColors.error);
      case NotificationType.availability:
        return (
          icon: Icons.local_parking,
          color: AppColors.primary,
        );
      case NotificationType.ai:
        return (
          icon: Icons.auto_awesome_rounded,
          color: AppColors.accent,
        );
    }
  }

  String _timeAgo(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return Formatters.shortDate(time);
  }
}