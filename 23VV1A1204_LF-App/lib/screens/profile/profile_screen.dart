import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/item_provider.dart';
import '../../utils/constants.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final itemProvider = context.watch<ItemProvider>();
    final user = auth.user;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('Not logged in')),
      );
    }

    final myPosts = itemProvider.getMyPosts(user.id);
    final myLost = itemProvider.getMyLostPosts(user.id);
    final myFound = itemProvider.getMyFoundPosts(user.id);
    final myRecovered = itemProvider.getMyRecoveredPosts(user.id);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const SizedBox(height: 20),
              CircleAvatar(
                radius: 50,
                backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                child: Text(
                  user.fullName.isNotEmpty ? user.fullName[0].toUpperCase() : '?',
                  style: const TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                user.fullName,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                user.email,
                style: TextStyle(
                  fontSize: 14,
                  color: isDark ? Colors.white54 : AppColors.textSecondary,
                ),
              ),
              if (user.phone != null) ...[
                const SizedBox(height: 4),
                Text(
                  user.phone!,
                  style: TextStyle(
                    fontSize: 14,
                    color: isDark ? Colors.white54 : AppColors.textSecondary,
                  ),
                ),
              ],
              const SizedBox(height: 24),
              Row(
                children: [
                  _buildStat('Posts', '${myPosts.length}', isDark),
                  _buildStat('Lost', '${myLost.length}', isDark),
                  _buildStat('Found', '${myFound.length}', isDark),
                  _buildStat('Recovered', '${myRecovered.length}', isDark),
                ],
              ),
              const SizedBox(height: 24),
              _buildMenuItem(context, Icons.article_outlined, AppStrings.myPosts, () {
                Navigator.pushNamed(context, '/my-posts');
              }, isDark),
              _buildMenuItem(context, Icons.bookmark_outline, AppStrings.savedItems, () {
                Navigator.pushNamed(context, '/saved');
              }, isDark),
              _buildMenuItem(context, Icons.notifications_outlined, AppStrings.notifications, () {
                Navigator.pushNamed(context, '/notifications');
              }, isDark),
              _buildMenuItem(context, Icons.settings_outlined, AppStrings.settings, () {
                Navigator.pushNamed(context, '/settings');
              }, isDark),
              const SizedBox(height: 16),
              _buildMenuItem(context, Icons.logout, AppStrings.logout, () {
                _showLogoutDialog(context);
              }, isDark, isDestructive: true),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStat(String label, String value, bool isDark) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        margin: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkCard : Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: isDark ? Colors.white54 : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuItem(
    BuildContext context,
    IconData icon,
    String title,
    VoidCallback onTap,
    bool isDark, {
    bool isDestructive = false,
  }) {
    return ListTile(
      leading: Icon(
        icon,
        color: isDestructive ? AppColors.error : (isDark ? Colors.white70 : AppColors.textPrimary),
      ),
      title: Text(
        title,
        style: TextStyle(
          color: isDestructive ? AppColors.error : (isDark ? Colors.white : AppColors.textPrimary),
          fontWeight: FontWeight.w500,
        ),
      ),
      trailing: Icon(
        Icons.chevron_right,
        color: isDark ? Colors.white38 : Colors.grey,
      ),
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () {
              Navigator.pop(context);
              context.read<AuthProvider>().logout();
              Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
            },
            child: const Text('Logout', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
