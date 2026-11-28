import 'package:flutter/material.dart';
import 'dashboard_screen.dart';
import 'calculator_screen.dart';
import 'history_screen.dart';
import 'usage_screen.dart';

class MainScreen extends StatefulWidget {
  final int initialIndex;

  const MainScreen({super.key, this.initialIndex = 0});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  void _navigateToIndex(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      DashboardScreen(
        onNavigateToCalculator: () => _navigateToIndex(1),
        onNavigateToHistory: () => _navigateToIndex(2),
        onNavigateToUsage: () => _navigateToIndex(3),
      ),
      CalculatorScreen(onSaved: () => _navigateToIndex(2)),
      HistoryScreen(onNavigateToCalculator: () => _navigateToIndex(1)),
      UsageScreen(onNavigateToCalculator: () => _navigateToIndex(1)),
    ];

    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: _navigateToIndex,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.calculate_outlined),
            selectedIcon: Icon(Icons.calculate),
            label: 'Calculator',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history),
            label: 'History',
          ),
          NavigationDestination(
            icon: Icon(Icons.water_damage_outlined),
            selectedIcon: Icon(Icons.water_damage),
            label: 'Usage & Guide',
          ),
        ],
      ),
    );
  }
}
