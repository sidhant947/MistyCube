import 'dart:math';
import 'package:material_ui/material_ui.dart';

class StarryBackground extends StatefulWidget {
  final Widget child;

  const StarryBackground({super.key, required this.child});

  @override
  State<StarryBackground> createState() => _StarryBackgroundState();
}

class _StarryBackgroundState extends State<StarryBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF0B132B),
            Color(0xFF162447),
            Color(0xFF1F4068),
          ],
          stops: [0.0, 0.55, 1.0],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              return CustomPaint(
                painter: _StarsPainter(phase: _controller.value),
              );
            },
          ),
          widget.child,
        ],
      ),
    );
  }
}

class _Star {
  final double x;
  final double y;
  final double radius;
  final double twinkleOffset;

  const _Star(this.x, this.y, this.radius, this.twinkleOffset);
}

class _StarsPainter extends CustomPainter {
  final double phase;
  static final List<_Star> _stars = _generateStars();

  const _StarsPainter({required this.phase});

  static List<_Star> _generateStars() {
    final rng = Random(42);
    return List.generate(55, (_) {
      return _Star(
        rng.nextDouble(),
        rng.nextDouble() * 0.72,
        0.7 + rng.nextDouble() * 1.4,
        rng.nextDouble() * 2 * pi,
      );
    });
  }

  @override
  void paint(Canvas canvas, Size size) {
    final auroraCenter = Offset(size.width * 0.5, size.height * 0.45);
    final auroraPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFF3A6EA5).withValues(alpha: 0.22),
          const Color(0xFF1B3B6F).withValues(alpha: 0.08),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCircle(center: auroraCenter, radius: size.width * 0.75),
      );
    canvas.drawCircle(auroraCenter, size.width * 0.75, auroraPaint);

    final paint = Paint()..style = PaintingStyle.fill;
    for (final star in _stars) {
      final alpha =
          0.25 + 0.55 * (0.5 + 0.5 * sin(phase * 2 * pi + star.twinkleOffset));
      paint.color = Colors.white.withValues(alpha: alpha);
      canvas.drawCircle(
        Offset(star.x * size.width, star.y * size.height),
        star.radius,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _StarsPainter oldDelegate) {
    return oldDelegate.phase != phase;
  }
}
