import 'package:flutter/material.dart';

import '../../utils/helpers.dart';

class AppAvatar extends StatelessWidget {
  const AppAvatar({
    super.key,
    required this.name,
    this.avatar = '',
    this.radius = 28,
    this.onTap,
  });

  final String name;
  final String avatar;
  final double radius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = Helpers.colorFor(name);
    final borderRadius = radius * 0.35;

    Widget content;
    if (avatar.isNotEmpty) {
      content = Container(
        width: radius * 2,
        height: radius * 2,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(borderRadius),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        alignment: Alignment.center,
        child: Text(
          avatar,
          style: TextStyle(fontSize: radius),
        ),
      );
    } else {
      content = Container(
        width: radius * 2,
        height: radius * 2,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [color, Color.lerp(color, scheme.primary, 0.4)!],
          ),
          borderRadius: BorderRadius.circular(borderRadius),
        ),
        alignment: Alignment.center,
        child: Text(
          Helpers.initials(name),
          style: TextStyle(
            color: Colors.white,
            fontSize: radius * 0.8,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
    }

    if (onTap == null) return content;
    return InkWell(
      borderRadius: BorderRadius.circular(borderRadius),
      onTap: onTap,
      child: content,
    );
  }
}