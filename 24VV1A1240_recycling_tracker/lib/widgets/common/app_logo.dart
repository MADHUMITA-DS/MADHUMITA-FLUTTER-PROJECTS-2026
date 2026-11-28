import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// The Recycling Tracker logo - reused on the welcome, login,
/// signup and about screens.
class AppLogo extends StatelessWidget {
  final double size;
  final bool showShadow;

  const AppLogo({super.key, this.size = 96, this.showShadow = true});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.lightGreen, AppTheme.darkGreen],
        ),
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: AppTheme.primaryGreen.withValues(alpha: 0.32),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ]
            : null,
      ),
      child: Icon(Icons.recycling, color: Colors.white, size: size * 0.52),
    );
  }
}
