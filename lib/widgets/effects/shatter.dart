import 'dart:math';
import 'package:flutter/material.dart';

class ShatterEffect extends StatefulWidget {
  final Offset position;
  final int count;
  final Duration duration;
  final VoidCallback? onComplete;
  final List<Color> colors;

  const ShatterEffect({
    super.key,
    required this.position,
    this.count = 12,
    this.duration = const Duration(milliseconds: 800),
    this.onComplete,
    this.colors = const [
      Color(0xFF9E9E9E),
      Color(0xFFBDBDBD),
      Color(0xFF8D8D8D),
    ],
  });

  @override
  State<ShatterEffect> createState() => _ShatterEffectState();
}

class _Shard {
  Offset offset;
  Offset velocity;
  double life;
  double size;
  double angle;
  double angularVelocity;
  Color color;

  _Shard(
    this.offset,
    this.velocity,
    this.life,
    this.size,
    this.angle,
    this.angularVelocity,
    this.color,
  );
}

class _ShatterEffectState extends State<ShatterEffect>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctl;
  late final List<_Shard> _shards;
  final _rnd = Random();

  @override
  void initState() {
    super.initState();
    _shards = List.generate(widget.count, (i) {
      final speed = 30 + _rnd.nextDouble() * 120;
      final angle = _rnd.nextDouble() * pi * 2;
      final size = 4.0 + _rnd.nextDouble() * 10.0;
      final av = (_rnd.nextDouble() - 0.5) * 6.0;
      final color = widget.colors[_rnd.nextInt(widget.colors.length)];
      return _Shard(
        widget.position,
        Offset(cos(angle), sin(angle)) * speed,
        1.0,
        size,
        angle,
        av,
        color,
      );
    });

    _ctl = AnimationController(vsync: this, duration: widget.duration)
      ..addListener(() {
        final t = _ctl.value;
        for (var s in _shards) {
          s.life = 1.0 - t;
          s.offset = s.offset + s.velocity * (1 / 60);
          // drag
          s.velocity *= 0.92;
          s.angle += s.angularVelocity * (1 / 60);
        }
        setState(() {});
      })
      ..addStatusListener((st) {
        if (st == AnimationStatus.completed) widget.onComplete?.call();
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
        painter: _ShatterPainter(_shards),
        size: Size.infinite,
      ),
    );
  }
}

class _ShatterPainter extends CustomPainter {
  final List<_Shard> shards;
  _ShatterPainter(this.shards);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    for (var s in shards) {
      final alpha = (s.life * 255).clamp(0, 255).toInt();
      paint.color = s.color.withAlpha(alpha);
      canvas.save();
      canvas.translate(s.offset.dx, s.offset.dy);
      canvas.rotate(s.angle);
      final rect = Rect.fromCenter(
        center: Offset.zero,
        width: s.size,
        height: s.size * 0.6,
      );
      canvas.drawRect(rect, paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
