import 'package:flutter/material.dart';


/// Consistent brand mark used on splash, auth screens, app bars and rails.
class AppLogo extends StatelessWidget {
  const AppLogo({
    super.key,
    this.size = 46,
    this.showName = true,
    this.nameText = 'Volunteer Finder',
    this.light = false,
    this.iconSize,
  });

  final double size;
  final bool showName;
  final String nameText;
  final bool light;
  final double? iconSize;

  @override
  Widget build(BuildContext context) {
    final mark = SizedBox(
      width: size,
      height: size,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.26),
        child: Image.asset(
          'logo.jpg',
          width: size,
          height: size,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.high,
        ),
      ),
    );

    if (!showName) return mark;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            nameText,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
              color: light ? Colors.white : null,
            ),
          ),
        ),
      ],
    );
  }
}
