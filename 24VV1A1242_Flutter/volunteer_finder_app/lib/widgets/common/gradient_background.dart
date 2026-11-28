import 'package:flutter/material.dart';

import '../../app/design_system.dart';

/// A full-bleed, soft gradient background with subtle decorative blobs.
///
/// Replaces plain white/gray scaffolds on auth and empty-type screens while
/// keeping the content readable.
class GradientBackground extends StatelessWidget {
  const GradientBackground({
    super.key,
    required this.child,
    this.colors,
    this.showBlobs = true,
    this.blobIntensity = 0.5,
  });

  final Widget child;
  final List<Color>? colors;
  final bool showBlobs;
  final double blobIntensity;

  static const List<Color> _defaultColors = [
    Color(0xFFE3F5F1),
    Color(0xFFEAF2FF),
    Color(0xFFF4F0FF),
    Color(0xFFFDF3E7),
  ];

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors ?? _defaultColors,
          stops: const [0, 0.4, 0.75, 1],
        ),
      ),
      child: Stack(
        children: [
          if (showBlobs) ...[
            Positioned(
              top: -110,
              left: -90,
              child: _Blob(
                size: 360,
                color: AppColors.brandMist.withValues(alpha: blobIntensity),
              ),
            ),
            Positioned(
              top: 120,
              right: -120,
              child: _Blob(
                size: 420,
                color: AppColors.secondaryMist.withValues(alpha: blobIntensity),
              ),
            ),
            Positioned(
              bottom: -140,
              left: 80,
              child: _Blob(
                size: 380,
                color: AppColors.sunshineMist.withValues(alpha: blobIntensity * 0.7),
              ),
            ),
            Positioned(
              bottom: -80,
              right: 60,
              child: _Blob(
                size: 280,
                color: AppColors.accentMist.withValues(alpha: blobIntensity * 0.8),
              ),
            ),
          ],
          child,
        ],
      ),
    );
  }
}

class _Blob extends StatelessWidget {
  const _Blob({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color, color.withValues(alpha: 0)],
            stops: const [0, 1],
          ),
        ),
      ),
    );
  }
}