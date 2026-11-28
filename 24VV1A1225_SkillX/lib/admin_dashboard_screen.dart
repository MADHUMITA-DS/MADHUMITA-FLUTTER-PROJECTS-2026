import 'package:flutter/material.dart';

import 'admin_exchange_monitoring_screen.dart';
import 'admin_reports_screen.dart';
import 'admin_user_management_screen.dart';
import 'database/session_service.dart';
import 'database_viewer_screen.dart';
import 'login_screen.dart';
import 'theme/skillx_colors.dart';
import 'theme/skillx_typography.dart';
import 'widgets/skillx_animation.dart';
import 'widgets/skillx_ui.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    if (!SessionService.isLoggedIn || !SessionService.isAdmin) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
        );
      });
    }

    return Scaffold(
      backgroundColor: SkillXColors.background,
      appBar: AppBar(
        title: Text(
          'Admin Dashboard',
          style: SkillXTypography.headlineSmall.copyWith(
            fontSize: 21,
            fontWeight: FontWeight.w800,
            color: SkillXColors.ink,
          ),
        ),
        backgroundColor: SkillXColors.background,
        foregroundColor: SkillXColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        actions: [
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout),
            onPressed: () {
              SessionService.clearSession();
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (route) => false,
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: SkillXColors.linear(
                      SkillXColors.gradientBluePurple,
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.admin_panel_settings_rounded,
                    color: Colors.white,
                    size: 27,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Welcome back, Admin',
                        style: SkillXTypography.titleLarge.copyWith(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: SkillXColors.ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Manage the SkillX community',
                        style: SkillXTypography.bodyMedium.copyWith(
                          fontSize: 13,
                          color: SkillXColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            LayoutBuilder(
              builder: (context, constraints) {
                final columns =
                    constraints.maxWidth > 600 ? 2 : 1;

                final tools = <Widget>[
                  _AdminToolCard(
                    icon: Icons.people_outline,
                    title: 'User Management',
                    subtitle: 'Review and manage SkillX users',
                    iconGradient: SkillXColors.gradientBluePurple,
                    iconColor: SkillXColors.blue,
                    onTap: () => _open(context, const AdminUserManagementScreen()),
                  ),
                  _AdminToolCard(
                    icon: Icons.swap_horiz,
                    title: 'Exchange Monitoring',
                    subtitle: 'Monitor exchange requests and activity',
                    iconGradient: SkillXColors.gradientPurplePink,
                    iconColor: SkillXColors.purple,
                    onTap: () => _open(context, const AdminExchangeMonitoringScreen()),
                  ),
                  _AdminToolCard(
                    icon: Icons.flag_outlined,
                    title: 'Reports',
                    subtitle: 'Review submitted reports',
                    iconGradient: SkillXColors.gradientOrangePink,
                    iconColor: SkillXColors.orange,
                    onTap: () => _open(context, const AdminReportsScreen()),
                  ),
                  _AdminToolCard(
                    icon: Icons.storage_outlined,
                    title: 'Database Viewer',
                    subtitle: 'Inspect local application data',
                    iconGradient: SkillXColors.gradientCyanBlue,
                    iconColor: SkillXColors.cyan,
                    onTap: () => _open(context, const DatabaseViewerScreen()),
                  ),
                ];

                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: tools.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 14,
                    childAspectRatio: 2.15,
                  ),
                  itemBuilder: (context, index) =>
                      StaggeredReveal(index: index, child: tools[index]),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  static void _open(BuildContext context, Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }
}

class _AdminToolCard extends StatelessWidget {
  const _AdminToolCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    required this.iconGradient,
    required this.iconColor,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final List<Color> iconGradient;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return SkillXCard(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  gradient: SkillXColors.linear(iconGradient),
                  borderRadius: BorderRadius.circular(15),
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 25, color: Colors.white),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        color: SkillXColors.ink,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right,
                    color: SkillXColors.textSecondary,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: SkillXColors.textSecondary,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}