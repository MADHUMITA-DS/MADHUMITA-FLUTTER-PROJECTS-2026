import 'package:flutter/material.dart';

import '../../services/app_scope.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/common/app_snackbar.dart';
import '../../widgets/common/confirm_dialog.dart';
import '../../widgets/common/settings_tile.dart';
import '../../widgets/common/simple_bar_chart.dart';
import '../welcome/welcome_screen.dart';
import 'about_screen.dart';
import 'change_password_screen.dart';
import 'edit_profile_screen.dart';
import 'notifications_screen.dart';

/// "Profile" tab - shows the details of the logged in user.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _logout(BuildContext context) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Logout',
      message: 'Are you sure you want to logout from Recycling Tracker?',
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
    final user = data.activeUser;
    final records = data.recordsForUser(user.id);
    final requests = data.requestsForUser(user.id);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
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
                            user.initials,
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primaryGreen,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          user.fullName,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textDark,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          user.email,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: AppTheme.textGrey,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: StatTile(
                                value: '${user.points}',
                                label: 'Points',
                                icon: Icons.stars_outlined,
                                color: AppTheme.warningOrange,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: StatTile(
                                value: Format.weight(user.totalWasteKg),
                                label: 'Recycled',
                                icon: Icons.scale_outlined,
                                color: AppTheme.primaryGreen,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: StatTile(
                                value: '${requests.length}',
                                label: 'Pickups',
                                icon: Icons.local_shipping_outlined,
                                color: AppTheme.infoBlue,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Personal details',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textDark,
                          ),
                        ),
                        const SizedBox(height: 10),
                        _detail(
                          Icons.person_outline,
                          'Full name',
                          user.fullName,
                        ),
                        _detail(Icons.email_outlined, 'Email', user.email),
                        _detail(Icons.phone_outlined, 'Phone', user.phone),
                        _detail(Icons.home_outlined, 'Address', user.address),
                        _detail(Icons.location_on_outlined, 'Area', user.area),
                        _detail(
                          Icons.list_alt_outlined,
                          'Waste records',
                          '${records.length} records',
                        ),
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
                      icon: Icons.edit_outlined,
                      title: 'Edit Profile',
                      subtitle: 'Name, phone, address and area',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const EditProfileScreen(),
                        ),
                      ),
                    ),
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
                Center(
                  child: TextButton.icon(
                    onPressed: () {
                      AppSnack.info(context, 'Version 1.0.0');
                    },
                    icon: const Icon(Icons.verified_outlined, size: 18),
                    label: const Text('Recycling Tracker v1.0.0'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _detail(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppTheme.primaryGreen),
          const SizedBox(width: 12),
          SizedBox(
            width: 96,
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
