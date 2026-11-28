import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

class NoiseGaurdSidebar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final String userName;
  final String? userEmail;
  final int alertCount;
  final bool isLoggedIn;
  final VoidCallback onLogin;
  final VoidCallback onLogout;

  const NoiseGaurdSidebar({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.userName,
    this.userEmail,
    this.alertCount = 3,
    this.isLoggedIn = false,
    required this.onLogin,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: 270,
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.whiteCard,
        border: Border(
          right: BorderSide(
            color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
            width: 1.2,
          ),
        ),
      ),
      child: Column(
        children: [
          // Logo & Brand Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.primaryCoral, AppColors.vibrationAmethyst],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryCoral.withValues(alpha: 0.3),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.graphic_eq_rounded,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    RichText(
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: 'Noise',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: isDark
                                  ? AppColors.textPrimaryDark
                                  : AppColors.deepEspresso,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const TextSpan(
                            text: 'Gaurd',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: AppColors.primaryCoral,
                              letterSpacing: -0.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Environmental Shield Pro',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppColors.vibrationAmethyst,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          Divider(
            height: 1,
            color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
          ),

          const SizedBox(height: 12),

          // Navigation Links
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                _buildSectionHeader('MONITORING CONSOLE', isDark),
                _buildNavItem(
                  index: 0,
                  icon: Icons.dashboard_outlined,
                  selectedIcon: Icons.dashboard_rounded,
                  label: 'Dashboard',
                  isDark: isDark,
                ),
                _buildNavItem(
                  index: 1,
                  icon: Icons.mic_none_rounded,
                  selectedIcon: Icons.mic_rounded,
                  label: 'Noise Monitoring',
                  accentColor: AppColors.noiseMain,
                  isDark: isDark,
                ),
                _buildNavItem(
                  index: 2,
                  icon: Icons.vibration_rounded,
                  selectedIcon: Icons.vibration_rounded,
                  label: 'Vibration Monitoring',
                  accentColor: AppColors.vibrationAmethyst,
                  isDark: isDark,
                ),
                _buildNavItem(
                  index: 3,
                  icon: Icons.radar_rounded,
                  selectedIcon: Icons.radar_rounded,
                  label: 'Radiation Monitoring',
                  accentColor: AppColors.radiationMain,
                  isDark: isDark,
                ),

                const SizedBox(height: 16),
                _buildSectionHeader('INSIGHTS & RECORDS', isDark),
                _buildNavItem(
                  index: 4,
                  icon: Icons.bar_chart_outlined,
                  selectedIcon: Icons.bar_chart_rounded,
                  label: 'Analytics & Reports',
                  isDark: isDark,
                ),
                _buildNavItem(
                  index: 5,
                  icon: Icons.history_rounded,
                  selectedIcon: Icons.history_toggle_off_rounded,
                  label: 'Historical Data',
                  isDark: isDark,
                ),
                _buildNavItem(
                  index: 6,
                  icon: Icons.notifications_none_rounded,
                  selectedIcon: Icons.notifications_active_rounded,
                  label: 'Notifications',
                  badgeCount: alertCount,
                  isDark: isDark,
                ),

                const SizedBox(height: 16),
                _buildSectionHeader('SYSTEM & ACCOUNT', isDark),
                _buildNavItem(
                  index: 7,
                  icon: Icons.settings_outlined,
                  selectedIcon: Icons.settings_rounded,
                  label: 'Settings',
                  isDark: isDark,
                ),
                _buildNavItem(
                  index: 8,
                  icon: Icons.person_outline_rounded,
                  selectedIcon: Icons.person_rounded,
                  label: 'User Profile',
                  isDark: isDark,
                ),
              ],
            ),
          ),

          // User Profile Footer Card (Guest vs Authenticated)
          Container(
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.fromLTRB(12, 0, 12, 16),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkCard : AppColors.warmIvory,
              borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
              border: Border.all(
                color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
              ),
            ),
            child: isLoggedIn
                ? Row(
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor:
                            AppColors.primaryCoral.withValues(alpha: 0.15),
                        child: const Icon(
                          Icons.person_rounded,
                          color: AppColors.primaryCoral,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              userName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: isDark
                                    ? AppColors.textPrimaryDark
                                    : AppColors.deepEspresso,
                              ),
                            ),
                            Text(
                              userEmail ?? 'Session Active',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                color: isDark
                                    ? AppColors.textSecondaryDark
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.logout_rounded, size: 18),
                        color: AppColors.statusHigh,
                        tooltip: 'Logout',
                        onPressed: onLogout,
                      ),
                    ],
                  )
                : Row(
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor:
                            AppColors.peach.withValues(alpha: 0.3),
                        child: const Icon(
                          Icons.person_outline_rounded,
                          color: AppColors.deepEspresso,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Guest User',
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: isDark
                                    ? AppColors.textPrimaryDark
                                    : AppColors.deepEspresso,
                              ),
                            ),
                            Text(
                              'Explore Mode',
                              style: TextStyle(
                                fontSize: 11,
                                color: isDark
                                    ? AppColors.textSecondaryDark
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      ElevatedButton(
                        onPressed: onLogin,
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          backgroundColor: AppColors.primaryCoral,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          minimumSize: const Size(60, 32),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(AppTheme.radiusSmall),
                          ),
                        ),
                        child: const Text(
                          'Sign In',
                          style: TextStyle(
                              fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, bool isDark) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: isDark
              ? AppColors.textSecondaryDark.withValues(alpha: 0.6)
              : AppColors.textMuted,
          letterSpacing: 1.0,
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required IconData icon,
    required IconData selectedIcon,
    required String label,
    Color? accentColor,
    int? badgeCount,
    required bool isDark,
  }) {
    final isSelected = selectedIndex == index;
    final activeColor = accentColor ?? AppColors.primaryCoral;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 2.5),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
          onTap: () => onDestinationSelected(index),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected
                  ? activeColor.withValues(alpha: 0.12)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
              border: isSelected
                  ? Border.all(
                      color: activeColor.withValues(alpha: 0.35),
                      width: 1.2,
                    )
                  : null,
            ),
            child: Row(
              children: [
                Icon(
                  isSelected ? selectedIcon : icon,
                  size: 20,
                  color: isSelected
                      ? activeColor
                      : (isDark
                          ? AppColors.textSecondaryDark
                          : AppColors.textSecondary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                      color: isSelected
                          ? activeColor
                          : (isDark
                              ? AppColors.textPrimaryDark
                              : AppColors.deepEspresso),
                    ),
                  ),
                ),
                if (badgeCount != null && badgeCount > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.primaryCoral,
                      borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                    ),
                    child: Text(
                      badgeCount.toString(),
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

