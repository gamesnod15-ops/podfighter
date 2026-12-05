part of 'game_screen.dart';

// ─── Pickup effect ─────────────────────────────────────────────────────────
//
// When the ship picks up a diamond, crate or fuel can, the item bursts into
// sparkles, glowing motes fly into the ship, and the ship itself lights up:
// a coloured aura, two expanding rings and sparkles rising off the hull.

class _PickupMote {
  Offset pos;
  Offset vel;
  final Color color;
  double age = 0;
  _PickupMote(this.pos, this.vel, this.color);
}

final Paint _pickupGlowPaint = Paint()
  ..blendMode = BlendMode.plus
  ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
final Paint _pickupRingPaint = Paint()
  ..style = PaintingStyle.stroke
  ..blendMode = BlendMode.plus
  ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2);
final Paint _pickupCorePaint = Paint()..blendMode = BlendMode.plus;

extension _GameScreenPickupExt on _GameScreenState {
  /// Colour of the pickup effect for an item's asset path.
  Color _pickupColorFor(String path) {
    if (path == 'heal') return const Color(0xFF3DFF6E);
    if (path == 'fuel_tank') return const Color(0xFF5CFF7A);
    if (path.contains('box')) return const Color(0xFFFFD23F);
    if (path.contains('station')) return const Color(0xFFFFD23F);
    if (path.contains('red')) return const Color(0xFFFF4D6A);
    if (path.contains('blue')) return const Color(0xFF4DD8FF);
    if (path.contains('orange')) return const Color(0xFFFFA23A);
    return const Color(0xFFFFE27A);
  }

  /// Plays the pickup effect for an item collected at [at].
  void _pickupFx(Offset at, String path, String label) {
    final color = _pickupColorFor(path);
    final big = path.contains('box') || path.contains('station');
    _pickupColor = color;
    _pickupTime = _vfx.time;
    _pickupBig = big;
    _vfx.pickupBurst(at, color, big: big);
    // Motes that swirl out of the item and fly into the ship.
    final rnd = Random();
    final n = big ? 14 : 8;
    for (int i = 0; i < n; i++) {
      final a = rnd.nextDouble() * pi * 2;
      final sp = 4 + rnd.nextDouble() * 5;
      _pickupMotes.add(
        _PickupMote(at, Offset(cos(a) * sp, sin(a) * sp - 3), color),
      );
    }
    if (label.isNotEmpty) _showFloatingText(at.dx, at.dy - 20, label);
  }

  /// Moves the motes toward the ship (call once per frame).
  void _updatePickupMotes() {
    if (_pickupMotes.isEmpty) return;
    final c = _podCenter();
    for (int i = _pickupMotes.length - 1; i >= 0; i--) {
      final m = _pickupMotes[i];
      m.age += 0.016;
      final to = c - m.pos;
      final d = to.distance;
      if (d < 14 || m.age > 1.2) {
        _vfx.hit(c + Offset((Random().nextDouble() - 0.5) * 20, 0), m.color);
        _pickupMotes.removeAt(i);
        continue;
      }
      // Homing that gets stronger with age.
      final pull = 0.9 + m.age * 4;
      m.vel = (m.vel * 0.9) + to / d * pull;
      m.pos += m.vel;
    }
  }

  /// Draws the motes and the ship's glow (from the over-canvas).
  void _drawPickup(Canvas canvas) {
    for (final m in _pickupMotes) {
      _pickupGlowPaint.color = m.color.withValues(alpha: 0.8);
      canvas.drawCircle(m.pos, 9, _pickupGlowPaint);
      _pickupCorePaint.color = Colors.white;
      canvas.drawCircle(m.pos, 2.6, _pickupCorePaint);
    }

    final age = _vfx.time - _pickupTime;
    const dur = 0.7;
    if (age < 0 || age > dur) return;
    final t = age / dur;
    final c = _podCenter();
    final r = _shieldRadius;
    final col = _pickupColor;
    final k = _pickupBig ? 1.35 : 1.0;

    // Soft coloured aura around the hull.
    final aura = (1 - t) * (t < 0.15 ? t / 0.15 : 1);
    _pickupGlowPaint.color = col.withValues(alpha: 0.45 * aura);
    canvas.drawCircle(c, r * 0.95 * k, _pickupGlowPaint);

    // Two expanding rings.
    for (int i = 0; i < 2; i++) {
      final tt = (t - i * 0.18).clamp(0.0, 1.0);
      if (tt <= 0 || tt >= 1) continue;
      final e = 1 - pow(1 - tt, 3).toDouble();
      _pickupRingPaint
        ..color = Color.lerp(col, Colors.white, 0.35)!
            .withValues(alpha: (1 - tt) * 0.95)
        ..strokeWidth = 4 * (1 - tt) + 1;
      canvas.drawCircle(c, r * (0.5 + e * 1.0) * k, _pickupRingPaint);
    }

    // Sparkles rising off the hull.
    final rnd = Random(_pickupTime.hashCode);
    for (int i = 0; i < 10; i++) {
      final x = c.dx + (rnd.nextDouble() - 0.5) * r * 1.6;
      final y0 = c.dy + (rnd.nextDouble() - 0.3) * r;
      final y = y0 - t * (60 + rnd.nextDouble() * 50);
      final a = (1 - t) * (0.6 + rnd.nextDouble() * 0.4);
      _drawSparkle(canvas, Offset(x, y), 5 + rnd.nextDouble() * 4,
          Color.lerp(col, Colors.white, 0.5)!.withValues(alpha: a));
    }
  }

  void _drawSparkle(Canvas canvas, Offset p, double s, Color color) {
    _pickupCorePaint.color = color;
    final path = Path()
      ..moveTo(p.dx, p.dy - s)
      ..lineTo(p.dx + s * 0.22, p.dy - s * 0.22)
      ..lineTo(p.dx + s, p.dy)
      ..lineTo(p.dx + s * 0.22, p.dy + s * 0.22)
      ..lineTo(p.dx, p.dy + s)
      ..lineTo(p.dx - s * 0.22, p.dy + s * 0.22)
      ..lineTo(p.dx - s, p.dy)
      ..lineTo(p.dx - s * 0.22, p.dy - s * 0.22)
      ..close();
    canvas.drawPath(path, _pickupCorePaint);
  }
}
