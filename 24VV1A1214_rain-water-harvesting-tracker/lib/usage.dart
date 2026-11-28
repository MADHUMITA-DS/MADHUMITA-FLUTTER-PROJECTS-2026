import 'package:flutter/material.dart';
import 'screens/usage_screen.dart';

/// Legacy export/wrapper for UsagePage
class UsagePage extends StatelessWidget {
  final VoidCallback? onNavigateToCalculator;

  const UsagePage({super.key, this.onNavigateToCalculator});

  @override
  Widget build(BuildContext context) {
    return UsageScreen(
      onNavigateToCalculator:
          onNavigateToCalculator ?? () => Navigator.pop(context),
    );
  }
}
