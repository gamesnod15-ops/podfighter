import 'dart:math';

import 'package:flutter/material.dart';

/// Simple one-shot particle burst. Not highly optimized but fine for small
/// bursts (<= 30 particles). Use pooling for heavy usage.
class ParticleBurst extends StatefulWidget {
  final Offset position; // local position inside the provided Stack
  final int count;
  final Color color;
  final Duration duration;
  final VoidCallback? onComplete;

  const ParticleBurst({
    super.key,
    required this.position,
    this.count = 14,
    this.color = Colors.amber,
    this.duration = const Duration(milliseconds: 650),
    this.onComplete,
  });

  @override
  State<ParticleBurst> createState() => _ParticleBurstState();
}

class _Particle {
  Offset offset;
  Offset velocity;
  double life;
  _Particle(this.offset, this.velocity, this.life);
}

class _ParticleBurstState extends State<ParticleBurst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctl;
  late final List<_Particle> _parts;
  final _rnd = Random();

  @override
  void initState() {
    super.initState();
    _parts = List.generate(widget.count, (i) {
      final speed = 40 + _rnd.nextDouble() * 140;
      final angle = (_rnd.nextDouble() * pi * 2);
      return _Particle(
        widget.position,
        Offset(cos(angle), sin(angle)) * speed,
        1.0,
      );
    });

    _ctl = AnimationController(vsync: this, duration: widget.duration)
      ..addListener(() {
        final t = _ctl.value;
        for (var p in _parts) {
          p.life = 1.0 - t;
          p.offset = p.offset + p.velocity * (1 / 60);
          // apply simple drag
          p.velocity *= 0.92;
        }
        setState(() {});
      })
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed) widget.onComplete?.call();
      });

    _ctl.forward();
  }

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(
        painter: _ParticlePainter(_parts, widget.color),
        size: Size.infinite,
      ),
    );
  }
}

class _ParticlePainter extends CustomPainter {
  final List<_Particle> parts;
  final Color color;
  _ParticlePainter(this.parts, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    for (var p in parts) {
      final alpha = (p.life * 255).clamp(0, 255).toInt();
      paint.color = color.withAlpha(alpha);
      canvas.drawCircle(p.offset, 3.0 + p.life * 3.0, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
