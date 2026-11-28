import 'package:flutter/material.dart';

import '../../models/waste_record.dart';
import '../../services/app_scope.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/common/animations.dart';
import '../../widgets/common/page_layout.dart';
import '../../widgets/common/section_header.dart';
import '../../widgets/common/settings_tile.dart';
import '../../widgets/dashboard_stat_card.dart';
import 'area_tracker_screen.dart';
import 'bus_tracker_screen.dart';
import 'notifications_screen.dart';
import 'pickup_request_screen.dart';

/// Home tab - the dashboard of the normal user.
class HomeScreen extends StatelessWidget {
  /// Called when a quick action needs another bottom navigation tab.
  final void Function(int index) onOpenTab;

  const HomeScreen({super.key, required this.onOpenTab});

  @override
  Widget build(BuildContext context) {
    final data = AppScope.watch(context);
    final user = data.activeUser;
    final area = data.areaByName(user.area);
    final recyclingRate = area?.recyclingRate ?? 0;
    final unread = data.unreadNotificationCount;
    final recentRecords = data.recordsForUser(user.id).take(3).toList();

    return SafeArea(
      child: PageLayout(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          _GreetingHeader(
            name: user.shortName,
            area: user.area,
            address: user.address,
            unreadCount: unread,
            points: user.points,
          ),
          const SizedBox(height: 20),
          const SectionHeader(
            title: 'Your activity',
            subtitle: 'Live numbers from this session',
          ),
          const SizedBox(height: 12),
          StatGrid(
            children: [
              DashboardStatCard(
                title: 'Recycling Points',
                value: '${user.points}',
                subtitle:
                    '+${data.recordsForUser(user.id).length * 10} this week',
                icon: Icons.stars_outlined,
                color: AppTheme.orange,
              ),
              DashboardStatCard(
                title: 'Total Waste Recycled',
                value: Format.weight(user.totalWasteKg),
                subtitle: 'All time',
                icon: Icons.recycling,
                color: AppTheme.green,
              ),
              DashboardStatCard(
                title: 'Pickup Requests',
                value: '${data.activeUserPendingRequestCount}',
                subtitle: 'Waiting for pickup',
                icon: Icons.local_shipping_outlined,
                color: AppTheme.blue,
                onTap: () => onOpenTab(2),
              ),
              DashboardStatCard(
                title: 'Area Recycling',
                value: Format.percent(recyclingRate),
                subtitle: user.area,
                icon: Icons.donut_large_outlined,
                color: AppTheme.violet,
                onTap: () => _openAreaTracker(context),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const SectionHeader(title: 'Quick actions'),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              // 2 columns on a phone, 4 columns on a wide screen.
              final columns = (constraints.maxWidth / 150).floor().clamp(2, 4);
              final itemWidth =
                  (constraints.maxWidth - spacing(columns)) / columns;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                _QuickAction(
                  width: itemWidth,
                  icon: Icons.add_circle_outline,
                  label: 'Add Waste',
                  color: AppTheme.green,
                  onTap: () => onOpenTab(1),
                ),
                _QuickAction(
                  width: itemWidth,
                  icon: Icons.event_available_outlined,
                  label: 'Request Pickup',
                  color: AppTheme.blue,
                  onTap: () => _openPickupRequest(context),
                ),
                _QuickAction(
                  width: itemWidth,
                  icon: Icons.route_outlined,
                  label: 'Track Pickup',
                  color: AppTheme.orange,
                  onTap: () => onOpenTab(2),
                ),
                _QuickAction(
                  width: itemWidth,
                  icon: Icons.history,
                  label: 'History',
                  color: AppTheme.violet,
                  onTap: () => onOpenTab(3),
                ),
                ],
              );
            },
          ),
          const SizedBox(height: 24),
          const SectionHeader(title: 'Your area'),
          const SizedBox(height: 12),
          SettingsGroup(
            children: [
              SettingsTile(
                icon: Icons.location_city_outlined,
                title: 'Area Recycling Tracker',
                subtitle: user.area,
                onTap: () => _openAreaTracker(context),
              ),
              SettingsTile(
                icon: Icons.local_shipping_outlined,
                title: 'Recycling Bus Tracker',
                subtitle: '${data.totalBusCount} buses on duty',
                color: AppTheme.infoBlue,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const BusTrackerScreen()),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          SectionHeader(
            title: 'Recent activity',
            actionLabel: 'View all',
            onAction: () => onOpenTab(3),
          ),
          const SizedBox(height: 12),
          if (recentRecords.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const Icon(
                      Icons.eco_outlined,
                      size: 44,
                      color: AppTheme.primaryGreen,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'No recycling activity yet.',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Add your first waste entry to start earning points.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: AppTheme.textGrey),
                    ),
                  ],
                ),
              ),
            )
          else
            StaggeredList(
              children: [
                for (final record in recentRecords) _RecentTile(record: record),
              ],
            ),
        ],
      ),
    );
  }

  double spacing(int columns) => 12 * (columns - 1);

  void _openAreaTracker(BuildContext context) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const AreaTrackerScreen()));
  }

  void _openPickupRequest(BuildContext context) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const PickupRequestScreen()));
  }
}

class _GreetingHeader extends StatelessWidget {
  final String name;
  final String area;
  final String address;
  final int unreadCount;
  final int points;

  const _GreetingHeader({
    required this.name,
    required this.area,
    required this.address,
    required this.unreadCount,
    required this.points,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTheme.radius),
        gradient: AppTheme.userDashboardGradient,
        boxShadow: [
          BoxShadow(
            color: AppTheme.blue.withValues(alpha: 0.2),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.recycling, color: Colors.white, size: 26),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Recycling Tracker',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Notifications',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const NotificationsScreen(),
                  ),
                ),
                icon: Badge(
                  isLabelVisible: unreadCount > 0,
                  label: Text('$unreadCount'),
                  backgroundColor: Colors.white,
                  textColor: AppTheme.primaryGreen,
                  child: const Icon(
                    Icons.notifications_none,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'Hello, $name 👋',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(
                Icons.location_on_outlined,
                color: Colors.white70,
                size: 16,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  '$area - $address',
                  maxLines: 2,
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(AppTheme.smallRadius),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              children: [
                const Icon(Icons.stars, color: Colors.white, size: 18),
                const SizedBox(width: 8),
                Flexible(
                  child: CountUpText(
                    '$points recycling points',
                    maxLines: 1,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  final double width;
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickAction({
    required this.width,
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: PressableScale(
        child: Card(
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(AppTheme.smallRadius),
                    ),
                    child: Icon(icon, color: color, size: 26),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textDark,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RecentTile extends StatelessWidget {
  final WasteRecord record;

  const _RecentTile({required this.record});

  @override
  Widget build(BuildContext context) {
    final color = record.category.color;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(AppTheme.smallRadius),
          ),
          child: Icon(record.category.icon, color: color, size: 20),
        ),
        title: Text(
          record.category.label,
          style: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
            color: AppTheme.textDark,
          ),
        ),
        subtitle: Text(
          '${Format.weight(record.weightKg)} - ${Format.date(record.date)}',
          style: const TextStyle(fontSize: 12.5, color: AppTheme.textGrey),
        ),
        trailing: Text(
          '+${record.pointsEarned}',
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: AppTheme.primaryGreen,
          ),
        ),
      ),
    );
  }
}
