import 'package:flutter/material.dart';

import '../../services/app_scope.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common/confirm_dialog.dart';
import '../../widgets/common/page_layout.dart';
import '../../widgets/common/settings_tile.dart';
import '../user/about_screen.dart';
import '../user/change_password_screen.dart';
import '../user/notifications_screen.dart';
import '../welcome/welcome_screen.dart';

/// Admin profile: account details and the same options as the user profile.
class AdminProfileScreen extends StatelessWidget {
  const AdminProfileScreen({super.key});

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

  @override
  Widget build(BuildContext context) {
    final data = AppScope.watch(context);
    final admin = data.currentUser ?? data.activeUser;

    return Scaffold(
      appBar: AppBar(title: const Text('Admin Profile')),
      body: SafeArea(
        child: PageLayout(
          maxWidth: 620,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 38,
                      backgroundColor: AppTheme.softGreen,
                      child: Text(
                        admin.initials,
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryGreen,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      admin.fullName,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Administrator',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.primaryGreen,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Divider(height: 1),
                    const SizedBox(height: 12),
                    _row(Icons.email_outlined, 'Email', admin.email),
                    _row(Icons.phone_outlined, 'Phone', admin.phone),
                    _row(Icons.home_outlined, 'Office', admin.address),
                    _row(Icons.location_on_outlined, 'Area', admin.area),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Options',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppTheme.textDark,
              ),
            ),
            const SizedBox(height: 10),
            SettingsGroup(
              children: [
                SettingsTile(
                  icon: Icons.lock_outline,
                  title: 'Change Password',
                  color: AppTheme.infoBlue,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const ChangePasswordScreen(),
                    ),
                  ),
                ),
                SettingsTile(
                  icon: Icons.notifications_none,
                  title: 'Notifications',
                  color: AppTheme.warningOrange,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const NotificationsScreen(),
                    ),
                  ),
                ),
                SettingsTile(
                  icon: Icons.info_outline,
                  title: 'About App',
                  color: AppTheme.lightGreen,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const AboutScreen()),
                  ),
                ),
                SettingsTile(
                  icon: Icons.logout,
                  title: 'Logout',
                  color: AppTheme.dangerRed,
                  onTap: () => _logout(context),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Icon(
                      Icons.storage_outlined,
                      color: AppTheme.primaryGreen,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'This admin panel works on local sample data. '
                        'Changes are kept only until the app is closed.',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppTheme.textGrey,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _row(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppTheme.primaryGreen),
          const SizedBox(width: 12),
          SizedBox(
            width: 70,
            child: Text(
              label,
              style: const TextStyle(fontSize: 13.5, color: AppTheme.textGrey),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: AppTheme.textDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
