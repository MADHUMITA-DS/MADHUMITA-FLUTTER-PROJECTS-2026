import 'package:flutter/material.dart';
import 'screens/calculator_screen.dart';

/// Legacy export/wrapper for CalculatePage
class CalculatePage extends StatelessWidget {
  const CalculatePage({super.key});

  @override
  Widget build(BuildContext context) {
    return const CalculatorScreen();
  }
}
