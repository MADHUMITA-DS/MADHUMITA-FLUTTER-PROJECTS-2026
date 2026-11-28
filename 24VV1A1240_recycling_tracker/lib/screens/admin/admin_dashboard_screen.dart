import 'package:flutter/material.dart';

import '../../services/app_scope.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/common/animations.dart';
import '../../widgets/common/confirm_dialog.dart';
import '../../widgets/common/page_layout.dart';
import '../../widgets/common/settings_tile.dart';
import '../../widgets/dashboard_stat_card.dart';
import '../user/about_screen.dart';
import '../user/area_tracker_screen.dart';
import '../user/notifications_screen.dart';
import '../welcome/welcome_screen.dart';
import 'admin_areas_screen.dart';
import 'admin_buses_screen.dart';
import 'admin_pickup_requests_screen.dart';
import 'admin_profile_screen.dart';
import 'admin_reports_screen.dart';
import 'admin_users_screen.dart';
import 'admin_waste_verification_screen.dart';

/// Admin home screen with the main statistics and links to every
/// management screen.
class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  Future<void> _logout(BuildContext context) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Logout',
      message: 'Are you sure you want to logout from the admin panel?',
      confirmLabel: 'Logout',
    );
    if (!confirmed || !context.mounted) return;

    AppScope.read(context).logout();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
      (route) => false,
    );
  }

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    final data = AppScope.watch(context);
    final admin = data.currentUser ?? data.activeUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        actions: [
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout),
            onPressed: () => _logout(context),
          ),
        ],
      ),
      body: SafeArea(
        child: PageLayout(
          maxWidth: 800,
          children: [
            _AdminHeader(
              name: admin.fullName,
              area: admin.area,
              email: admin.email,
            ),
            const SizedBox(height: 20),
            const Text(
              'Statistics',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppTheme.textDark,
              ),
            ),
            const SizedBox(height: 12),
            StatGrid(
              children: [
                DashboardStatCard(
                  title: 'Total Users',
                  value: '${data.totalUserCount}',
                  subtitle: 'Active accounts',
                  icon: Icons.groups_outlined,
                  color: AppTheme.blue,
                  onTap: () => _open(context, const AdminUsersScreen()),
                ),
                DashboardStatCard(
                  title: 'Total Waste Collected',
                  value: Format.weight(data.totalWasteCollectedKg),
                  subtitle: 'All records',
                  icon: Icons.recycling,
                  color: AppTheme.green,
                  onTap: () => _open(context, const AdminReportsScreen()),
                ),
                DashboardStatCard(
                  title: 'Pending Requests',
                  value: '${data.pendingRequestCount}',
                  subtitle: 'Need a bus',
                  icon: Icons.pending_actions_outlined,
                  color: AppTheme.orange,
                  onTap: () =>
                      _open(context, const AdminPickupRequestsScreen()),
                ),
                DashboardStatCard(
                  title: 'Completed Pickups',
                  value: '${data.completedPickupCount}',
                  subtitle: 'Out of ${data.totalPickupRequestCount}',
                  icon: Icons.check_circle_outline,
                  color: AppTheme.teal,
                ),
                DashboardStatCard(
                  title: 'Total Areas',
                  value: '${data.totalAreaCount}',
                  subtitle: '${data.totalBusCount} buses',
                  icon: Icons.location_city_outlined,
                  color: AppTheme.violet,
                  onTap: () => _open(context, const AdminAreasScreen()),
                ),
                DashboardStatCard(
                  title: 'Recycling Rate',
                  value: Format.percent(data.overallRecyclingRate),
                  subtitle: 'City average',
                  icon: Icons.donut_large_outlined,
                  color: AppTheme.indigo,
                  onTap: () => _open(context, const AreaTrackerScreen()),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Text(
              'Manage',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppTheme.textDark,
              ),
            ),
            const SizedBox(height: 12),
            FadeSlideIn(
              delay: const Duration(milliseconds: 120),
              child: SettingsGroup(
                children: [
                  SettingsTile(
                    icon: Icons.people_outline,
                    title: 'Users',
                    subtitle: '${data.totalUserCount} registered users',
                    color: AppTheme.blue,
                    onTap: () => _open(context, const AdminUsersScreen()),
                  ),
                  SettingsTile(
                    icon: Icons.location_city_outlined,
                    title: 'Areas',
                    subtitle: '${data.totalAreaCount} recycling areas',
                    color: AppTheme.violet,
                    onTap: () => _open(context, const AdminAreasScreen()),
                  ),
                  SettingsTile(
                    icon: Icons.local_shipping_outlined,
                    title: 'Recycling Buses',
                    subtitle: '${data.totalBusCount} collection buses',
                    color: AppTheme.orange,
                    onTap: () => _open(context, const AdminBusesScreen()),
                  ),
                  SettingsTile(
                    icon: Icons.pending_actions_outlined,
                    title: 'Pickup Requests',
                    subtitle: '${data.pendingRequestCount} pending',
                    color: AppTheme.yellow,
                    onTap: () =>
                        _open(context, const AdminPickupRequestsScreen()),
                  ),
                  SettingsTile(
                    icon: Icons.verified_outlined,
                    title: 'Waste Verification',
                    subtitle: 'Verify or reject user records',
                    color: AppTheme.green,
                    onTap: () =>
                        _open(context, const AdminWasteVerificationScreen()),
                  ),
                  SettingsTile(
                    icon: Icons.insights_outlined,
                    title: 'Area Tracker',
                    subtitle: 'Recycling statistics of every area',
                    color: AppTheme.indigo,
                    onTap: () => _open(context, const AreaTrackerScreen()),
                  ),
                  SettingsTile(
                    icon: Icons.bar_chart_outlined,
                    title: 'Reports',
                    subtitle: 'Waste and pickup reports',
                    color: AppTheme.teal,
                    onTap: () => _open(context, const AdminReportsScreen()),
                  ),
                  SettingsTile(
                    icon: Icons.admin_panel_settings_outlined,
                    title: 'Admin Profile',
                    subtitle: 'Account, notifications and about',
                    color: AppTheme.red,
                    onTap: () => _open(context, const AdminProfileScreen()),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            SettingsGroup(
              children: [
                SettingsTile(
                  icon: Icons.notifications_none,
                  title: 'Notifications',
                  color: AppTheme.warningOrange,
                  onTap: () => _open(context, const NotificationsScreen()),
                ),
                SettingsTile(
                  icon: Icons.info_outline,
                  title: 'About App',
                  color: AppTheme.lightGreen,
                  onTap: () => _open(context, const AboutScreen()),
                ),
              ],
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _AdminHeader extends StatelessWidget {
  final String name;
  final String area;
  final String email;

  const _AdminHeader({
    required this.name,
    required this.area,
    required this.email,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTheme.radius),
        gradient: AppTheme.adminGradient,
        boxShadow: [
          BoxShadow(
            color: AppTheme.green.withValues(alpha: 0.25),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.admin_panel_settings,
              color: Colors.white,
              size: 30,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Admin Dashboard',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$name - $area',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
                Text(
                  email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
