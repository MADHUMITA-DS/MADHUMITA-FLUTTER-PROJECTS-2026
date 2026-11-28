import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class RouteVisual extends StatelessWidget {
  final Color background;
  final Color pathColor;
  final double height;

  const RouteVisual({
    super.key,
    this.background = AppColors.sky,
    this.pathColor = AppColors.primary,
    this.height = 180,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.banner),
      child: SizedBox(
        height: height,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            return CustomPaint(
              painter: _RoutePainter(
                background: background,
                pathColor: pathColor,
              ),
              child: Stack(
                children: [
                  Positioned(
                    left: width * 0.07,
                    top: height * 0.14,
                    child: _mapPin(
                      Icons.trip_origin_rounded,
                      AppColors.primary,
                    ),
                  ),
                  Positioned(
                    right: width * 0.08,
                    bottom: height * 0.11,
                    child: _mapPin(
                      Icons.location_on_rounded,
                      AppColors.accent,
                    ),
                  ),
                  Positioned(
                    left: width * 0.49,
                    top: height * 0.44,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: 1),
                      duration: MediaQuery.of(context).disableAnimations
                          ? Duration.zero
                          : const Duration(milliseconds: 520),
                      curve: Curves.easeOutCubic,
                      builder: (context, progress, child) => Transform.translate(
                        offset: Offset(8 * (1 - progress), 0),
                        child: child,
                      ),
                      child: DecoratedBox(
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Color(0x180E2341),
                              blurRadius: 12,
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: Icon(
                            Icons.directions_car_filled_rounded,
                            size: height < 140 ? 20 : 26,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _mapPin(IconData icon, Color color) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.96),
        shape: BoxShape.circle,
        boxShadow: const [
          BoxShadow(
            color: Color(0x160E2341),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Icon(icon, size: 18, color: color),
      ),
    );
  }
}

class _RoutePainter extends CustomPainter {
  final Color background;
  final Color pathColor;

  const _RoutePainter({required this.background, required this.pathColor});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = background);
    _drawSunAndClouds(canvas, size);
    _drawHills(canvas, size);
    _drawRoad(canvas, size);
  }

  void _drawSunAndClouds(Canvas canvas, Size size) {
    final sun = Paint()..color = AppColors.yellow;
    canvas.drawCircle(
      Offset(size.width * 0.78, size.height * 0.22),
      size.height * 0.13,
      sun,
    );
    final cloud = Paint()..color = Colors.white.withValues(alpha: 0.88);
    for (final center in [
      Offset(size.width * 0.37, size.height * 0.21),
      Offset(size.width * 0.57, size.height * 0.14),
    ]) {
      canvas
        ..drawCircle(center, size.height * 0.055, cloud)
        ..drawCircle(
          center.translate(size.height * 0.055, size.height * 0.015),
          size.height * 0.07,
          cloud,
        )
        ..drawCircle(
          center.translate(size.height * 0.12, size.height * 0.03),
          size.height * 0.05,
          cloud,
        );
    }
  }

  void _drawHills(Canvas canvas, Size size) {
    final distant = Paint()..color = AppColors.lavender.withValues(alpha: 0.7);
    final distantPath = Path()
      ..moveTo(0, size.height * 0.62)
      ..quadraticBezierTo(
        size.width * 0.25,
        size.height * 0.39,
        size.width * 0.48,
        size.height * 0.64,
      )
      ..quadraticBezierTo(
        size.width * 0.73,
        size.height * 0.38,
        size.width,
        size.height * 0.63,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(distantPath, distant);

    final near = Paint()..color = AppColors.mint.withValues(alpha: 0.92);
    final nearPath = Path()
      ..moveTo(0, size.height * 0.76)
      ..quadraticBezierTo(
        size.width * 0.24,
        size.height * 0.55,
        size.width * 0.48,
        size.height * 0.79,
      )
      ..quadraticBezierTo(
        size.width * 0.77,
        size.height * 0.58,
        size.width,
        size.height * 0.77,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(nearPath, near);
  }

  void _drawRoad(Canvas canvas, Size size) {
    final route = Path()
      ..moveTo(size.width * 0.12, size.height * 0.35)
      ..cubicTo(
        size.width * 0.38,
        size.height * 0.27,
        size.width * 0.36,
        size.height * 0.84,
        size.width * 0.88,
        size.height * 0.76,
      );
    final road = Paint()
      ..color = Colors.white.withValues(alpha: 0.82)
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.height * 0.15
      ..strokeCap = StrokeCap.round;
    final centerLine = Paint()
      ..color = pathColor.withValues(alpha: 0.78)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawPath(route, road)
      ..drawPath(route, centerLine);
  }

  @override
  bool shouldRepaint(covariant _RoutePainter oldDelegate) =>
      oldDelegate.pathColor != pathColor ||
      oldDelegate.background != background;
}
