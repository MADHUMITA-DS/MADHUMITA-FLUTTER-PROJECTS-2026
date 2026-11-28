import 'package:flutter/material.dart';
import 'screens/history_screen.dart';

/// Legacy export/wrapper for HistoryPage
class HistoryPage extends StatelessWidget {
  final VoidCallback? onNavigateToCalculator;

  const HistoryPage({super.key, this.onNavigateToCalculator});

  @override
  Widget build(BuildContext context) {
    return HistoryScreen(
      onNavigateToCalculator:
          onNavigateToCalculator ?? () => Navigator.pop(context),
    );
  }
}
