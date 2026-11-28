import 'package:flutter/material.dart';
import '../../data/mock_data.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final notifications = MockData.notifications;

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.notifications),
        actions: [
          TextButton(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('All notifications marked as read')),
              );
            },
            child: const Text('Mark all read'),
          ),
        ],
      ),
      body: notifications.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.notifications_none, size: 64, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text(
                    AppStrings.emptyNotifications,
                    style: TextStyle(
                      fontSize: 18,
                      color: isDark ? Colors.white54 : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            )
          : ListView.builder(
              itemCount: notifications.length,
              itemBuilder: (context, index) {
                final notif = notifications[index];
                return Container(
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: isDark ? Colors.white10 : AppColors.divider,
                        width: 0.5,
                      ),
                    ),
                  ),
                  child: ListTile(
                    leading: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: notif.itemId != null
                            ? AppColors.primary.withValues(alpha: 0.1)
                            : (isDark ? AppColors.darkSurface : Colors.grey[100]),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        notif.itemId != null ? Icons.notifications_active : Icons.notifications,
                        color: notif.itemId != null ? AppColors.primary : (isDark ? Colors.white54 : Colors.grey),
                        size: 22,
                      ),
                    ),
                    title: Text(
                      notif.title,
                      style: TextStyle(
                        fontWeight: notif.isRead ? FontWeight.normal : FontWeight.w600,
                        color: isDark ? Colors.white : AppColors.textPrimary,
                      ),
                    ),
                    subtitle: Text(
                      notif.body,
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark ? Colors.white54 : AppColors.textSecondary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: Text(
                      Helpers.timeAgo(notif.createdAt),
                      style: TextStyle(
                        fontSize: 11,
                        color: isDark ? Colors.white38 : Colors.grey,
                      ),
                    ),
                    onTap: () {
                      if (notif.itemId != null) {
                        Navigator.pushNamed(
                          context,
                          '/item-details',
                          arguments: notif.itemId,
                        );
                      }
                    },
                  ),
                );
              },
            ),
    );
  }
}
