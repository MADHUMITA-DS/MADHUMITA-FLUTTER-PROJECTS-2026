import 'package:flutter/material.dart';
import 'screens/main_screen.dart';

/// Legacy entry point or standalone Dashboard wrapper
class Dashboard extends StatelessWidget {
  const Dashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return const MainScreen(initialIndex: 0);
  }
}
