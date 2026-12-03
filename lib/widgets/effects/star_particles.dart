import 'dart:math';
import 'package:flutter/material.dart';

class StarParticles extends StatefulWidget {
  final bool active;
  final double speedMultiplier; // 1.0 = normal, 0 = stopped

  const StarParticles({
    super.key,
    this.active = true,
    this.speedMultiplier = 1.0,
  });

  @override
  // ignore: library_private_types_in_public_api
  _StarParticlesState createState() => _StarParticlesState();
}

class _StarParticlesState extends State<StarParticles>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;
  final Random _random = Random();
  final List<Offset> _stars = [];

  void _startController() {
    _controller ??= AnimationController(
      duration: const Duration(seconds: 15),
      vsync: this,
    )..repeat();
  }

  void _stopController() {
    _controller?.dispose();
    _controller = null;
  }

  @override
  void initState() {
    super.initState();
    // Generate initial star positions
    for (int i = 0; i < 20; i++) {
      _stars.add(Offset(_random.nextDouble(), _random.nextDouble()));
    }

    if (widget.active) _startController();
  }

  @override
  void didUpdateWidget(covariant StarParticles oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active) {
      if (widget.active) {
        _startController();
      } else {
        _stopController();
      }
    }
  }

  @override
  void dispose() {
    _stopController();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_controller == null) return const SizedBox.shrink();
    return AnimatedBuilder(
      animation: _controller!,
      builder: (context, child) {
        return CustomPaint(
          painter: _StarPainter(
            _stars,
            _random,
            _controller!.value,
            widget.speedMultiplier,
          ),
          size: Size.infinite,
        );
      },
    );
  }
}

class _StarPainter extends CustomPainter {
  final List<Offset> stars;
  final Random random;
  final double animationValue;
  final double speedMultiplier;

  _StarPainter(
    this.stars,
    this.random,
    this.animationValue,
    this.speedMultiplier,
  );

  @override
  void paint(Canvas canvas, Size size) {
    // Palette: light yellow, light blue, light red, very light white
    const palette = [
      Color(0xFFFFF3A6), // light yellow
      Color(0xFFB6FEFF), // light blue
      Color(0xFFFFB3B3), // light red/pink
      Color.fromARGB(48, 255, 255, 255), // very light white (low alpha)
    ];

    for (var star in stars) {
      final dx = star.dx * size.width;
      final dy =
          (star.dy + (animationValue * speedMultiplier)) % 1.0 * size.height;

      // Choose a deterministic index per star so colors don't flicker each frame
      final idx =
          (((star.dx * 1000).floor()) + ((star.dy * 1000).floor())) %
          palette.length;
      final color = palette[idx];

      final bool isDim = (color.a * 255).round() == 48;
      final double coreAlpha = isDim ? 0.35 : 1.0;

      // Soft glow (no blur — just a larger circle with low alpha)
      final glowPaint = Paint()
        ..color = color.withAlpha((coreAlpha * 25).round())
        ..style = PaintingStyle.fill;
      canvas.drawCircle(Offset(dx, dy), 8, glowPaint);

      // Star core
      final corePaint = Paint()
        ..color = color.withAlpha((coreAlpha * 255).round())
        ..style = PaintingStyle.fill;
      canvas.drawCircle(Offset(dx, dy), isDim ? 1.5 : 3.0, corePaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
