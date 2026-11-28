import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'analytics_screen.dart';
import 'dashboard_screen.dart';
import 'history_screen.dart';
import 'monitor_screen.dart';
import 'profile_screen.dart';

class MainContainer extends StatefulWidget {
  final String userName;

  const MainContainer({super.key, this.userName = 'NoiseGuard User'});

  @override
  State<MainContainer> createState() => _MainContainerState();
}

class _MainContainerState extends State<MainContainer> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _selectedIndex == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        setState(() => _selectedIndex = 0);
      },
      child: _buildScaffold(context),
    );
  }

  Widget _buildScaffold(BuildContext context) {
    final isDesktopWidth = MediaQuery.of(context).size.width >= 800;

    final pages = [
      DashboardScreen(
        onStartMonitoring: () => setState(() => _selectedIndex = 1),
        onViewHistory: () => setState(() => _selectedIndex = 2),
      ),
      const MonitorScreen(),
      HistoryScreen(
        onStartMonitoring: () => setState(() => _selectedIndex = 1),
      ),
      const AnalyticsScreen(),
      ProfileScreen(userName: widget.userName),
    ];

    if (isDesktopWidth) {
      // Desktop Windows Responsive Layout with NavigationRail
      return Scaffold(
        backgroundColor: AppColors.darkBackground,
        body: Row(
          children: [
            NavigationRail(
              backgroundColor: AppColors.darkSurface,
              selectedIndex: _selectedIndex,
              onDestinationSelected: (index) {
                setState(() {
                  _selectedIndex = index;
                });
              },
              extended: MediaQuery.of(context).size.width >= 1100,
              leading: Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.graphic_eq_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    if (MediaQuery.of(context).size.width >= 1100) ...[
                      const SizedBox(width: 12),
                      const Text(
                        'NOISEGUARD',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.5,
                          fontSize: 16,
                          color: AppColors.textPrimaryDark,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              destinations: const [
                NavigationRailDestination(
                  icon: Icon(Icons.dashboard_outlined),
                  selectedIcon: Icon(
                    Icons.dashboard_rounded,
                    color: AppColors.primaryLight,
                  ),
                  label: Text('Dashboard'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.mic_none_rounded),
                  selectedIcon: Icon(
                    Icons.mic_rounded,
                    color: AppColors.primaryLight,
                  ),
                  label: Text('Monitor'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.history_outlined),
                  selectedIcon: Icon(
                    Icons.history_rounded,
                    color: AppColors.primaryLight,
                  ),
                  label: Text('History'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.bar_chart_outlined),
                  selectedIcon: Icon(
                    Icons.bar_chart_rounded,
                    color: AppColors.primaryLight,
                  ),
                  label: Text('Analytics'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.person_outline_rounded),
                  selectedIcon: Icon(
                    Icons.person_rounded,
                    color: AppColors.primaryLight,
                  ),
                  label: Text('Profile'),
                ),
              ],
            ),
            const VerticalDivider(
              thickness: 1,
              width: 1,
              color: AppColors.darkBorder,
            ),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: pages[_selectedIndex],
              ),
            ),
          ],
        ),
      );
    }

    // Standard Mobile / Narrow Layout with Bottom NavigationBar
    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        child: pages[_selectedIndex],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.mic_none_rounded),
            selectedIcon: Icon(Icons.mic_rounded),
            label: 'Monitor',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history_rounded),
            label: 'History',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart_rounded),
            label: 'Analytics',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
