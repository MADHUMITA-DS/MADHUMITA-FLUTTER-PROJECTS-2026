import 'package:flutter/material.dart';

/// Wraps a child (usually an icon) with a small count badge shown in the
/// top-right corner. Renders the child untouched when [count] is zero.
class CountBadge extends StatelessWidget {
  final int count;
  final Widget child;
  final Color? color;

  const CountBadge({
    super.key,
    required this.count,
    required this.child,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    if (count <= 0) return child;

    final badgeColor = color ?? Theme.of(context).colorScheme.error;
    final label = count > 9 ? '9+' : '$count';

    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        Positioned(
          top: -4,
          right: -6,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
            decoration: BoxDecoration(
              color: badgeColor,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: Theme.of(context).bottomNavigationBarTheme.backgroundColor ??
                    Theme.of(context).scaffoldBackgroundColor,
                width: 1.5,
              ),
            ),
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 9,
                height: 1.3,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
