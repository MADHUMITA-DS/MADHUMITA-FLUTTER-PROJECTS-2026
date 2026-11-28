import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/app_notification.dart';
import '../../state/app_state.dart';
import '../../utils/helpers.dart';
import '../../widgets/common/empty_state.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final user = state.currentUser;
    if (user == null) return const SizedBox.shrink();

    final list = state.notificationsFor(user.uid);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          if (list.any((n) => !n.read))
            TextButton(
              onPressed: () => state.markNotificationsRead(),
              child: const Text('Mark all read'),
            ),
        ],
      ),
      body: list.isEmpty
          ? const EmptyState(
              icon: Icons.notifications_outlined,
              title: 'No Notifications',
              message: 'You have no notifications yet.',
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: list.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final n = list[index];
                return _NotificationTile(
                  notification: n,
                  onTap: () {},
                );
              },
            ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({
    required this.notification,
    required this.onTap,
  });

  final AppNotification notification;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final unread = !notification.read;
    final iconData = _iconFor(notification.type);

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 6),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: unread
              ? scheme.primaryContainer
              : scheme.surfaceContainerHighest,
          shape: BoxShape.circle,
        ),
        child: Icon(iconData, size: 20, color: scheme.primary),
      ),
      title: Text(
        notification.title,
        style: TextStyle(
          fontWeight: unread ? FontWeight.w700 : FontWeight.w600,
          fontSize: 14,
        ),
      ),
      subtitle: Text(
        notification.body,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12.5),
      ),
      trailing: Text(
        Helpers.compactDate(notification.createdAt),
        style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
      ),
      onTap: onTap,
    );
  }

  IconData _iconFor(String type) {
    switch (type) {
      case 'request':
        return Icons.request_page_outlined;
      case 'status':
        return Icons.check_circle_outline;
      case 'chat':
        return Icons.chat_bubble_outline;
      default:
        return Icons.notifications_outlined;
    }
  }
}