import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../services/app_scope.dart';
import '../../theme/app_theme.dart';
import 'add_waste_screen.dart';
import 'history_screen.dart';
import 'home_screen.dart';
import 'notifications_screen.dart';
import 'pickup_screen.dart';
import 'profile_screen.dart';

/// Bottom navigation shell of the normal user.
///
/// The five tabs are kept alive inside an [IndexedStack] so the user does not
/// lose the data typed inside a form when switching tabs.
class UserShell extends StatefulWidget {
  const UserShell({super.key});

  @override
  State<UserShell> createState() => _UserShellState();
}

class _UserShellState extends State<UserShell> {
  int _index = 0;
  int _tabAnimation = -1;

  late final List<Widget> _pages;

  static const List<String> _titles = [
    '',
    'Add Waste',
    'Pickup',
    'History',
    'Profile',
  ];

  @override
  void initState() {
    super.initState();
    _pages = [
      HomeScreen(onOpenTab: _openTab),
      AddWasteScreen(onSubmitted: () => _openTab(0)),
      const PickupScreen(),
      HistoryScreen(onAddWaste: () => _openTab(1)),
      const ProfileScreen(),
    ];
  }

  void _openTab(int index) {
    if (index == _index) return;
    setState(() {
      _index = index;
      _tabAnimation = index;
    });
  }

  /// Android back button: the first back press returns to the Home tab and
  /// the second one asks the user if the app should be closed.
  Future<void> _handleBack() async {
    if (_index != 0) {
      setState(() => _index = 0);
      return;
    }
    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radius),
        ),
        title: const Text('Exit app'),
        content: const Text('Do you want to close Recycling Tracker?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Stay'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(
              'Exit',
              style: TextStyle(
                color: AppTheme.dangerRed,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
    if (shouldExit ?? false) {
      await SystemNavigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final unread = AppScope.watch(context).unreadNotificationCount;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: Scaffold(
        appBar: _index == 0
            ? null
            : AppBar(
                title: Text(_titles[_index]),
                actions: [
                  IconButton(
                    tooltip: 'Notifications',
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const NotificationsScreen(),
                      ),
                    ),
                    icon: Badge(
                      isLabelVisible: unread > 0,
                      label: Text('$unread'),
                      child: const Icon(Icons.notifications_none),
                    ),
                  ),
                ],
              ),
        body: IndexedStack(
          index: _index,
          children: [
            for (var i = 0; i < _pages.length; i++)
              _TabFade(
                // Only animate the page the user actually switched to, so
                // returning to an already visited tab stays instant.
                animate: _tabAnimation == i,
                child: _pages[i],
              ),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (value) {
            if (value == _index) return;
            setState(() {
              _index = value;
              _tabAnimation = value;
            });
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.add_circle_outline),
              selectedIcon: Icon(Icons.add_circle),
              label: 'Add Waste',
            ),
            NavigationDestination(
              icon: Icon(Icons.local_shipping_outlined),
              selectedIcon: Icon(Icons.local_shipping),
              label: 'Pickup',
            ),
            NavigationDestination(
              icon: Icon(Icons.history_outlined),
              selectedIcon: Icon(Icons.history),
              label: 'History',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}

/// Soft fade + slide used when a bottom navigation tab is selected.
class _TabFade extends StatelessWidget {
  const _TabFade({required this.animate, required this.child});

  final bool animate;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!animate) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      child: child,
      builder: (context, value, page) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, 12 * (1 - value)),
          child: page,
        ),
      ),
    );
  }
}
