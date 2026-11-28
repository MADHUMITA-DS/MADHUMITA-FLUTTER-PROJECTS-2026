import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app/routes.dart';
import '../../models/user.dart';
import '../../models/vehicle.dart';
import '../../providers/auth_provider.dart';
import '../../utils/constants.dart';
import '../../widgets/theme_picker.dart';

class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final user = authProvider.user;
    bool notificationsEnabled = true;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(AppNumbers.paddingMedium),
        children: [
          const SizedBox(height: 8),
          _ProfileHeader(user: user),
          const SizedBox(height: 24),
          Text(
            'Account',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.directions_car_outlined, color: AppColors.primary),
              title: const Text('My Vehicles'),
              subtitle: Text(
                '${user?.vehicles.length ?? 0} vehicles',
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
              trailing: const Icon(Icons.chevron_right, color: AppColors.textHint),
              onTap: () => _showVehicles(context, user?.vehicles ?? const []),
            ),
          ),
          if ((user?.isAdmin ?? false) == true)
            Card(
              child: ListTile(
                leading: const Icon(Icons.admin_panel_settings_outlined, color: AppColors.primary),
                title: const Text(AppStrings.adminPanel),
                subtitle: const Text(
                  'Manage parking locations & bookings',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                ),
                trailing: const Icon(Icons.chevron_right, color: AppColors.textHint),
                onTap: () => Navigator.of(context).pushNamed(AppRoutes.admin),
              ),
            ),
          const SizedBox(height: 16),
          Text(
            'Settings',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: StatefulBuilder(
              builder: (context, setState) {
                return SwitchListTile(
                  secondary: const Icon(Icons.notifications_outlined, color: AppColors.primary),
                  title: const Text(AppStrings.notificationsEnabled),
                  value: notificationsEnabled,
                  onChanged: (v) => setState(() => notificationsEnabled = v),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Appearance',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Card(
            child: Column(
              children: [
                ThemeModeSelector(),
                Divider(height: 1),
                ThemeColorPicker(),
              ],
            ),
          ),
          const Card(
            child: ListTile(
              leading: Icon(Icons.language_outlined, color: AppColors.primary),
              title: Text(AppStrings.language),
              trailing: Text(
                'English',
                style: TextStyle(color: AppColors.textHint, fontSize: 14),
              ),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.help_outline, color: AppColors.primary),
              title: const Text(AppStrings.help),
              trailing: const Icon(Icons.chevron_right, color: AppColors.textHint),
              onTap: () => _showInfoDialog(context, 'Help & Support', 'Need help? Contact our support team at support@smartpark.in or call 1800-123-4567.'),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.info_outline, color: AppColors.primary),
              title: const Text(AppStrings.about),
              trailing: const Icon(Icons.chevron_right, color: AppColors.textHint),
              onTap: () => _showInfoDialog(context, 'About Smart Parking', 'Smart Parking System v1.0.0\n\nA college project demonstrating how technology and AI make parking easier, faster and more efficient.\n\nDeveloped with Flutter.'),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: const Icon(Icons.logout, color: AppColors.error),
              title: const Text(
                AppStrings.logout,
                style: TextStyle(color: AppColors.error),
              ),
              onTap: () {
                context.read<AuthProvider>().logout();
                Navigator.of(context).pushNamedAndRemoveUntil(
                  AppRoutes.login,
                  (route) => false,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showVehicles(BuildContext context, List<Vehicle> vehicles) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppNumbers.radiusLarge),
        ),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppNumbers.paddingMedium),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'My Vehicles',
                  style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                if (vehicles.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(AppNumbers.paddingLarge),
                    child: Text(
                      'No vehicles added yet.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  )
                else
                  ...vehicles.map((v) {
                    return ListTile(
                      leading: const Icon(
                        Icons.directions_car_outlined,
                        color: AppColors.primary,
                      ),
                      title: Text(v.displayName),
                      subtitle: Text(
                        '${v.typeLabel} · ${v.plateNumber}',
                        style: const TextStyle(fontSize: 13),
                      ),
                    );
                  }),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: const Text('Close'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showInfoDialog(BuildContext context, String title, String content) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  final User? user;

  const _ProfileHeader({this.user});

  @override
  Widget build(BuildContext context) {
    final name = user?.name ?? 'User';
    final email = user?.email ?? 'user@smartpark.in';
    final phone = user?.phone ?? '+91 00000 00000';
    final initials = user?.initials ?? '?';

    return Row(
      children: [
        CircleAvatar(
          radius: 36,
          backgroundColor: AppColors.primary,
          child: Text(
            initials,
            style: const TextStyle(
              fontSize: 28,
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                email,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                phone,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textHint,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}