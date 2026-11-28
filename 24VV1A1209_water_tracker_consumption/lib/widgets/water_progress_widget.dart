import 'package:flutter/material.dart';

class WaterProgressWidget extends StatelessWidget {
  final int consumed;
  final int goal;

  const WaterProgressWidget({
    super.key,
    required this.consumed,
    required this.goal,
  });

  @override
  Widget build(BuildContext context) {
    final progress = goal > 0 ? (consumed / goal).clamp(0.0, 1.0) : 0.0;
    final percent = (progress * 100).clamp(0.0, 100.0);
    final scheme = Theme.of(context).colorScheme;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: progress),
      duration: const Duration(milliseconds: 800),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return SizedBox(
          height: 230,
          width: 230,
          child: CustomPaint(
            painter: LiquidProgressPainter(
              progress: value,
              primary: scheme.primary,
              secondary: const Color(0xFF7DD3FC),
              accent: const Color(0xFFB6F0FF),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '${percent.round()}%',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${consumed}ml',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '/ ${goal}ml',
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: Colors.white70),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class LiquidProgressPainter extends CustomPainter {
  final double progress;
  final Color primary;
  final Color secondary;
  final Color accent;

  LiquidProgressPainter({
    required this.progress,
    required this.primary,
    required this.secondary,
    required this.accent,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2.5;
    final fillRect = Rect.fromCircle(center: center, radius: radius);
    final backgroundPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.18)
      ..style = PaintingStyle.fill;

    final strokePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    final ringPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.14)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8;

    canvas.drawCircle(center, radius + 18, ringPaint);
    canvas.drawCircle(center, radius, backgroundPaint);
    canvas.drawCircle(center, radius, strokePaint);

    final clipPath = Path()..addOval(fillRect);
    canvas.save();
    canvas.clipPath(clipPath);

    final waterHeight = size.height * (1 - progress);
    final wavePaint = Paint()
      ..shader = LinearGradient(
        colors: [primary, secondary, accent],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(fillRect);

    final fillPath = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, size.height - waterHeight)
      ..quadraticBezierTo(
        size.width * 0.25,
        size.height - waterHeight - 18,
        size.width * 0.5,
        size.height - waterHeight,
      )
      ..quadraticBezierTo(
        size.width * 0.75,
        size.height - waterHeight + 18,
        size.width,
        size.height - waterHeight,
      )
      ..lineTo(size.width, size.height)
      ..close();

    canvas.drawPath(fillPath, wavePaint);
    canvas.drawPath(
      Path()
        ..moveTo(0, size.height - waterHeight)
        ..quadraticBezierTo(
          size.width * 0.25,
          size.height - waterHeight - 16,
          size.width * 0.5,
          size.height - waterHeight,
        )
        ..quadraticBezierTo(
          size.width * 0.75,
          size.height - waterHeight + 16,
          size.width,
          size.height - waterHeight,
        ),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.2)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
