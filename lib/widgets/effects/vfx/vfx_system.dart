import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'package:pod_fighter/services/game_settings.dart';

import 'vfx_textures.dart';

/// GPU-friendly sprite batch. Collects tinted sprites per texture and draws
/// each texture with a single `drawRawAtlas` call.
///
/// Additive sprites (glow / bolt / core / flame) light up whatever is below
/// them, which is what gives plasma, fire and engines their "hot" look.
/// Smoke is drawn with normal alpha blending.
class VfxBatch {
  final _Atlas _smoke = _Atlas();
  final _Atlas _glow = _Atlas();
  final _Atlas _bolt = _Atlas();
  final _Atlas _core = _Atlas();
  final _Atlas _flame = _Atlas();

  /// Additive radial glow of [radius] px centred at (x, y).
  void glow(double x, double y, double radius, Color color) {
    if (radius <= 0.2 || color.a <= 0.004) return;
    _glow.add(x, y, radius / 32.0, 0, 32, 32, 64, 64, color);
  }

  /// Additive elongated plasma glow; [headY] is the front of the bolt.
  void bolt(double x, double headY, double length, Color color) {
    if (color.a <= 0.004) return;
    final s = length / 128.0;
    _bolt.add(x, headY + length * 0.32, s, 0, 16, 64, 32, 128, color);
  }

  /// Additive bright core capsule; [headY] is the front of the bolt.
  void core(double x, double headY, double length, Color color) {
    if (color.a <= 0.004) return;
    _core.add(x, headY, length / 92.0, 0, 8, 2, 16, 96, color);
  }

  /// Additive flame hanging down from the nozzle at (x, y).
  void flame(double x, double y, double length, Color color, {double angle = 0}) {
    if (length <= 0.5 || color.a <= 0.004) return;
    _flame.add(x, y, length / 86.0, angle, 16, 10, 32, 96, color);
  }

  /// Normal-blended smoke puff.
  void smoke(double x, double y, double radius, double rotation, Color color) {
    if (radius <= 0.2 || color.a <= 0.004) return;
    _smoke.add(x, y, radius / 64.0, rotation, 64, 64, 128, 128, color);
  }

  static final Paint _normalPaint = Paint()..filterQuality = FilterQuality.low;
  static final Paint _additivePaint = Paint()
    ..filterQuality = FilterQuality.low
    ..blendMode = BlendMode.plus;

  void flushNormal(Canvas canvas) {
    _smoke.draw(canvas, VfxTextures.smoke, _normalPaint);
  }

  void flushAdditive(Canvas canvas) {
    _glow.draw(canvas, VfxTextures.glow, _additivePaint);
    _flame.draw(canvas, VfxTextures.flame, _additivePaint);
    _bolt.draw(canvas, VfxTextures.bolt, _additivePaint);
    _core.draw(canvas, VfxTextures.boltCore, _additivePaint);
  }
}

class _Atlas {
  final List<double> _xf = [];
  final List<double> _rects = [];
  final List<int> _colors = [];

  void add(
    double x,
    double y,
    double scale,
    double rotation,
    double anchorX,
    double anchorY,
    double w,
    double h,
    Color color,
  ) {
    final scos = cos(rotation) * scale;
    final ssin = sin(rotation) * scale;
    _xf
      ..add(scos)
      ..add(ssin)
      ..add(x - scos * anchorX + ssin * anchorY)
      ..add(y - ssin * anchorX - scos * anchorY);
    _rects
      ..add(0)
      ..add(0)
      ..add(w)
      ..add(h);
    _colors.add(color.toARGB32());
  }

  void draw(Canvas canvas, ui.Image? image, Paint paint) {
    if (image == null || _colors.isEmpty) return;
    canvas.drawRawAtlas(
      image,
      Float32List.fromList(_xf),
      Float32List.fromList(_rects),
      Int32List.fromList(_colors),
      BlendMode.modulate,
      null,
      paint,
    );
  }
}

enum _Kind { glow, smoke, spark, debris }

class _Particle {
  _Kind kind;
  double x, y, vx, vy;
  double life;
  double delay;
  double age = 0;
  double size0, size1;
  double rot, vrot;
  double drag; // velocity multiplier per 1/60 s
  double gravity; // px/s^2 (positive = down)
  Color c0, c1;
  double stretch; // spark length in seconds of travel

  _Particle({
    required this.kind,
    required this.x,
    required this.y,
    this.vx = 0,
    this.vy = 0,
    required this.life,
    this.delay = 0,
    required this.size0,
    double? size1,
    this.rot = 0,
    this.vrot = 0,
    this.drag = 1,
    this.gravity = 0,
    required this.c0,
    Color? c1,
    this.stretch = 0.04,
  }) : size1 = size1 ?? size0,
       c1 = c1 ?? c0.withValues(alpha: 0);
}

class _Ring {
  final double x, y, r0, r1, life, width;
  final Color color;
  double age = 0;
  _Ring(this.x, this.y, this.r0, this.r1, this.life, this.width, this.color);
}

/// Particle-based visual effects system for the game screen.
///
/// Owns short-lived particles (explosions, sparks, smoke, thruster puffs) and
/// exposes two hooks the game uses to draw its persistent, state-driven glow
/// (engine flames, plasma bolts, collectible halos):
///  * [underBuilder] — drawn below game sprites,
///  * [overBuilder]  — drawn above game sprites, together with particles.
class VfxSystem extends ChangeNotifier {
  static const int _maxParticles = 900;

  final List<_Particle> _parts = [];
  final List<_Ring> _rings = [];
  final Random _rnd = Random();

  /// Seconds since the system started; handy for flicker/pulse animation.
  double time = 0;

  void Function(VfxBatch batch)? underBuilder;
  void Function(VfxBatch batch)? overBuilder;

  /// Free-form canvas drawing on top of everything in the "over" layer
  /// (laser beams, the energy shield).
  void Function(Canvas canvas)? overPainter;

  bool get hasParticles => _parts.isNotEmpty || _rings.isNotEmpty;

  void clear() {
    _parts.clear();
    _rings.clear();
    notifyListeners();
  }

  /// Advance the simulation; call once per frame.
  void tick(double dt) {
    if (dt <= 0) return;
    dt = dt.clamp(0.0, 0.05);
    time += dt;
    final frames = dt * 60.0;
    for (int i = _parts.length - 1; i >= 0; i--) {
      final p = _parts[i];
      p.age += dt;
      if (p.age < p.delay) continue;
      if (p.age - p.delay >= p.life) {
        _parts.removeAt(i);
        continue;
      }
      if (p.drag != 1) {
        final d = pow(p.drag, frames).toDouble();
        p.vx *= d;
        p.vy *= d;
      }
      p.vy += p.gravity * dt;
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.rot += p.vrot * dt;
    }
    for (int i = _rings.length - 1; i >= 0; i--) {
      final r = _rings[i];
      r.age += dt;
      if (r.age >= r.life) _rings.removeAt(i);
    }
    notifyListeners();
  }

  /// Grafik Kalitesi: low / medium drop part of the decorative particles
  /// (sparks, smoke, debris, trailing glow) and keep a smaller pool.
  void _add(_Particle p) {
    final q = GameSettings.instance.graphicsQuality;
    if (q < 2) {
      final decorative = p.kind != _Kind.glow || p.life > 0.2;
      final drop = q == 0 ? 0.5 : 0.25;
      if (decorative && _rnd.nextDouble() < drop) return;
    }
    final cap = q == 0 ? 350 : (q == 1 ? 600 : _maxParticles);
    while (_parts.length >= cap) {
      _parts.removeAt(0);
    }
    _parts.add(p);
  }

  double _rand(double a, double b) => a + _rnd.nextDouble() * (b - a);

  // ───────────────────────────── Emitters ─────────────────────────────────

  /// Fiery explosion: white flash, fireball, sparks, embers, debris, smoke
  /// and a shock ring. [scale] 1.0 ≈ a destroyed enemy or asteroid.
  void explosion(Offset at, {double scale = 1.0, Color? tint}) {
    final s = scale;
    final x = at.dx, y = at.dy;
    final hot = tint ?? const Color(0xFFFFB347);

    // 1) Flash + hot core + warm halo
    _add(_Particle(
      kind: _Kind.glow, x: x, y: y, life: 0.1,
      size0: 30 * s, size1: 62 * s,
      c0: const Color(0xFFFFFFFF), c1: const Color(0x00FFC070),
    ));
    _add(_Particle(
      kind: _Kind.glow, x: x, y: y, life: 0.28,
      size0: 22 * s, size1: 34 * s,
      c0: const Color(0xFFFFF0C0), c1: const Color(0x00FF8A20),
    ));
    _add(_Particle(
      kind: _Kind.glow, x: x, y: y, life: 0.5,
      size0: 55 * s, size1: 95 * s,
      c0: hot.withValues(alpha: 0.35), c1: const Color(0x00FF3000),
    ));

    // 2) Fireball blobs
    final fireballs = (12 * s).clamp(7, 26).round();
    for (int i = 0; i < fireballs; i++) {
      final a = _rnd.nextDouble() * pi * 2;
      final sp = _rand(25, 95) * s;
      final yellow = _rnd.nextDouble() < 0.35;
      _add(_Particle(
        kind: _Kind.glow, x: x, y: y,
        vx: cos(a) * sp, vy: sin(a) * sp,
        life: _rand(0.35, 0.7), drag: 0.9,
        size0: _rand(9, 16) * s, size1: _rand(24, 38) * s,
        c0: yellow ? const Color(0xD9FFD27A) : const Color(0xD9FF8C2A),
        c1: const Color(0x00B01800),
      ));
    }

    // Savaş Efektleri off: keep only the flash and fireball.
    if (!GameSettings.instance.battleEffects) return;

    // 3) Sparks
    final sparks = (24 * s).clamp(12, 48).round();
    for (int i = 0; i < sparks; i++) {
      final a = _rnd.nextDouble() * pi * 2;
      final sp = _rand(160, 460) * (0.6 + 0.4 * s);
      _add(_Particle(
        kind: _Kind.spark, x: x, y: y,
        vx: cos(a) * sp, vy: sin(a) * sp,
        life: _rand(0.25, 0.7), drag: 0.92, gravity: 60,
        size0: _rand(2.0, 3.4), size1: 0.8,
        c0: const Color(0xFFFFF4C8), c1: const Color(0x00FF5A00),
        stretch: _rand(0.04, 0.075),
      ));
    }

    // 4) Glowing embers (slow, long-lived)
    for (int i = 0; i < (8 * s).round(); i++) {
      final a = _rnd.nextDouble() * pi * 2;
      final sp = _rand(30, 140) * s;
      _add(_Particle(
        kind: _Kind.glow, x: x, y: y,
        vx: cos(a) * sp, vy: sin(a) * sp,
        life: _rand(0.6, 1.2), drag: 0.95, gravity: 25,
        size0: _rand(3, 6), size1: 1,
        c0: const Color(0xFFFFB040), c1: const Color(0x00FF3000),
      ));
    }

    // 5) Debris chunks
    for (int i = 0; i < (7 * s).round(); i++) {
      final a = _rnd.nextDouble() * pi * 2;
      final sp = _rand(60, 220) * s;
      _add(_Particle(
        kind: _Kind.debris, x: x, y: y,
        vx: cos(a) * sp, vy: sin(a) * sp,
        life: _rand(0.6, 1.1), drag: 0.96, gravity: 40,
        size0: _rand(2.0, 4.5) * s.clamp(0.8, 1.6), size1: 1.5,
        rot: _rnd.nextDouble() * pi, vrot: _rand(-9, 9),
        c0: const Color(0xFF4A3A33), c1: const Color(0x002A2020),
      ));
    }

    // 6) Smoke (starts slightly after the flash)
    for (int i = 0; i < (7 * s).clamp(4, 14).round(); i++) {
      final a = _rnd.nextDouble() * pi * 2;
      final sp = _rand(8, 45) * s;
      _add(_Particle(
        kind: _Kind.smoke, x: x + cos(a) * 6 * s, y: y + sin(a) * 6 * s,
        vx: cos(a) * sp, vy: sin(a) * sp - 6,
        life: _rand(0.9, 1.7), delay: _rand(0.04, 0.16), drag: 0.95,
        size0: _rand(12, 20) * s, size1: _rand(45, 70) * s,
        rot: _rnd.nextDouble() * pi * 2, vrot: _rand(-0.8, 0.8),
        c0: const Color(0x669A98A6), c1: const Color(0x00505060),
      ));
    }

    // 7) Shock ring
    _rings.add(_Ring(
      x, y, 8 * s, 70 * s, 0.38, 3.0 * s.clamp(0.8, 2.0),
      const Color(0xCCFFD596),
    ));
  }

  /// Small impact: flash + a few coloured sparks.
  void hit(Offset at, Color color) {
    final x = at.dx, y = at.dy;
    _add(_Particle(
      kind: _Kind.glow, x: x, y: y, life: 0.12,
      size0: 22, size1: 38,
      c0: const Color(0xFFFFFFFF), c1: color.withValues(alpha: 0),
    ));
    _add(_Particle(
      kind: _Kind.glow, x: x, y: y, life: 0.26,
      size0: 26, size1: 44,
      c0: color.withValues(alpha: 0.85), c1: color.withValues(alpha: 0),
    ));
    _rings.add(_Ring(x, y, 4, 26, 0.2, 2.2,
        Color.lerp(color, Colors.white, 0.5)!.withValues(alpha: 0.8)));
    for (int i = 0; i < 14; i++) {
      // Fan out around "up" (the bullet's travel direction).
      final a = -pi / 2 + _rand(-1.7, 1.7);
      final sp = _rand(140, 380);
      _parts.add(_Particle(
        kind: _Kind.spark, x: x, y: y,
        vx: cos(a) * sp, vy: sin(a) * sp,
        life: _rand(0.2, 0.45), drag: 0.9, gravity: 120,
        size0: 3.4, size1: 1.0,
        c0: const Color(0xFFFFF8E0),
        c1: Color.lerp(color, const Color(0xFFFFB040), 0.5)!.withValues(alpha: 0),
        stretch: 0.055,
      ));
    }
    // Hot glowing embers that linger after the sparks.
    for (int i = 0; i < 6; i++) {
      final a = -pi / 2 + _rand(-1.8, 1.8);
      final sp = _rand(60, 200);
      _parts.add(_Particle(
        kind: _Kind.glow, x: x, y: y,
        vx: cos(a) * sp, vy: sin(a) * sp,
        life: _rand(0.3, 0.55), drag: 0.9, gravity: 80,
        size0: _rand(6, 9), size1: 1.5,
        c0: const Color(0xFFFFE08A), c1: const Color(0x00FF5A10),
      ));
    }
    _parts.add(_Particle(
      kind: _Kind.smoke, x: x + _rand(-4, 4), y: y,
      vx: _rand(-16, 16), vy: _rand(10, 35),
      life: _rand(0.6, 0.9), drag: 0.93,
      size0: _rand(7, 10), size1: _rand(26, 36),
      rot: _rnd.nextDouble() * pi * 2, vrot: _rand(-1.5, 1.5),
      c0: const Color(0xB0C2C6D0), c1: const Color(0x00707080),
    ));
  }

  /// Energy shield collapsing: a bright flash, an expanding ring and
  /// shards of light flying outward from the shield's rim.
  void shieldBreak(Offset at, double radius, Color color) {
    final x = at.dx, y = at.dy;
    _add(_Particle(
      kind: _Kind.glow, x: x, y: y, life: 0.25,
      size0: radius * 1.2, size1: radius * 2.2,
      c0: Color.lerp(color, Colors.white, 0.5)!, c1: color.withValues(alpha: 0),
    ));
    _rings.add(_Ring(x, y, radius * 0.9, radius * 2.4, 0.45, 3.0,
        color.withValues(alpha: 0.9)));
    _rings.add(_Ring(x, y, radius * 0.7, radius * 1.6, 0.3, 2.0,
        const Color(0xCCFFFFFF)));
    for (int i = 0; i < 26; i++) {
      final a = i / 26 * pi * 2 + _rand(-0.1, 0.1);
      final sp = _rand(140, 330);
      _add(_Particle(
        kind: _Kind.spark,
        x: x + cos(a) * radius, y: y + sin(a) * radius,
        vx: cos(a) * sp, vy: sin(a) * sp,
        life: _rand(0.25, 0.5), drag: 0.9,
        size0: 2.0, size1: 0.6,
        c0: Color.lerp(color, Colors.white, 0.6)!, c1: color.withValues(alpha: 0),
        stretch: 0.05,
      ));
    }
  }

  /// Laser leaving a gun barrel: bright flash, a few sparks spraying
  /// forward and a small puff of smoke that drifts back.
  void muzzleBlast(Offset at, Color color) {
    final x = at.dx, y = at.dy;
    // Hot white core + coloured flash.
    _add(_Particle(
      kind: _Kind.glow, x: x, y: y, life: 0.1,
      size0: 34, size1: 12,
      c0: const Color(0xFFFFFFFF), c1: color.withValues(alpha: 0),
    ));
    _add(_Particle(
      kind: _Kind.glow, x: x, y: y - 4, life: 0.16,
      size0: 46, size1: 22,
      c0: color.withValues(alpha: 0.9), c1: color.withValues(alpha: 0),
    ));
    // Short flash ring around the barrel.
    _rings.add(_Ring(x, y, 4, 30, 0.2, 2.6,
        Color.lerp(color, Colors.white, 0.5)!.withValues(alpha: 0.85)));
    // Sparks spraying forward and to the sides (always shown).
    for (int i = 0; i < 16; i++) {
      final a = -pi / 2 + _rand(-1.2, 1.2);
      final sp = _rand(200, 480);
      _parts.add(_Particle(
        kind: _Kind.spark, x: x, y: y,
        vx: cos(a) * sp, vy: sin(a) * sp,
        life: _rand(0.18, 0.36), drag: 0.87, gravity: 90,
        size0: 3.4, size1: 1.0,
        c0: const Color(0xFFFFF8E0),
        c1: Color.lerp(color, const Color(0xFFFFB040), 0.5)!.withValues(alpha: 0),
        stretch: 0.05,
      ));
    }
    for (int i = 0; i < 5; i++) {
      final a = -pi / 2 + _rand(-1.4, 1.4);
      final sp = _rand(70, 220);
      _parts.add(_Particle(
        kind: _Kind.glow, x: x, y: y,
        vx: cos(a) * sp, vy: sin(a) * sp,
        life: _rand(0.25, 0.45), drag: 0.9, gravity: 60,
        size0: _rand(6, 9), size1: 1.5,
        c0: const Color(0xFFFFE08A), c1: const Color(0x00FF5A10),
      ));
    }
    // Smoke puffs drifting back from the barrel.
    for (int i = 0; i < 3; i++) {
      _parts.add(_Particle(
        kind: _Kind.smoke, x: x + _rand(-4, 4), y: y + 3,
        vx: _rand(-18, 18), vy: _rand(35, 75),
        life: _rand(0.7, 1.05), drag: 0.93,
        size0: _rand(7, 10), size1: _rand(26, 36),
        rot: _rnd.nextDouble() * pi * 2, vrot: _rand(-1.5, 1.5),
        c0: const Color(0xC8D0D5DE), c1: const Color(0x00707080),
      ));
    }
  }

  /// Muzzle flash at a gun barrel.
  void muzzle(Offset at, Color color) {
    if (!GameSettings.instance.battleEffects) return;
    _add(_Particle(
      kind: _Kind.glow, x: at.dx, y: at.dy, life: 0.09,
      size0: 16, size1: 8,
      c0: Color.lerp(color, Colors.white, 0.5)!, c1: color.withValues(alpha: 0),
    ));
  }

  /// Rocket exhaust: fire glow + a lingering smoke puff. Call every frame.
  void rocketTrail(Offset at) {
    _add(_Particle(
      kind: _Kind.glow, x: at.dx + _rand(-2, 2), y: at.dy, vy: 40,
      life: 0.12, size0: 11, size1: 4,
      c0: const Color(0xFFFFD080), c1: const Color(0x00FF4000),
    ));
    if (!GameSettings.instance.battleEffects) return;
    _add(_Particle(
      kind: _Kind.smoke, x: at.dx + _rand(-3, 3), y: at.dy + 4,
      vx: _rand(-10, 10), vy: _rand(10, 30),
      life: _rand(0.8, 1.3), drag: 0.95,
      size0: _rand(5, 8), size1: _rand(18, 28),
      rot: _rnd.nextDouble() * pi * 2, vrot: _rand(-1, 1),
      c0: const Color(0x80C6CAD6), c1: const Color(0x00707080),
    ));
  }

  /// Engine exhaust puff (blue plasma) moving downward from a nozzle.
  void thruster(Offset at, Color color, {double strength = 1}) {
    _add(_Particle(
      kind: _Kind.glow, x: at.dx + _rand(-3, 3), y: at.dy,
      vx: _rand(-12, 12), vy: _rand(110, 210) * strength,
      life: _rand(0.14, 0.26), drag: 0.97,
      size0: _rand(5, 8) * strength, size1: 1.5,
      c0: Color.lerp(color, Colors.white, 0.45)!, c1: color.withValues(alpha: 0),
    ));
  }

  /// Item picked up: a bright flash, a ring and glittering sparks.
  void pickupBurst(Offset at, Color color, {bool big = false}) {
    final x = at.dx, y = at.dy;
    final k = big ? 1.5 : 1.0;
    _parts.add(_Particle(
      kind: _Kind.glow, x: x, y: y, life: 0.16,
      size0: 30 * k, size1: 54 * k,
      c0: const Color(0xFFFFFFFF), c1: color.withValues(alpha: 0),
    ));
    _parts.add(_Particle(
      kind: _Kind.glow, x: x, y: y, life: 0.35,
      size0: 40 * k, size1: 70 * k,
      c0: color.withValues(alpha: 0.75), c1: color.withValues(alpha: 0),
    ));
    _rings.add(_Ring(x, y, 6, 52 * k, 0.32, 3.0,
        Color.lerp(color, Colors.white, 0.4)!.withValues(alpha: 0.95)));
    final n = big ? 26 : 16;
    for (int i = 0; i < n; i++) {
      final a = i / n * pi * 2 + _rand(-0.2, 0.2);
      final sp = _rand(120, 320) * k;
      _parts.add(_Particle(
        kind: _Kind.spark, x: x, y: y,
        vx: cos(a) * sp, vy: sin(a) * sp,
        life: _rand(0.25, 0.5), drag: 0.88,
        size0: 3.0, size1: 0.8,
        c0: const Color(0xFFFFFFFF), c1: color.withValues(alpha: 0),
        stretch: 0.04,
      ));
    }
  }

  /// A burning engine: big flickering tongues of fire streaming back from
  /// [at], with a hot core and thick dark smoke. Call every frame.
  /// [power] 0..1 grows the fire as the ship gets more damaged.
  void engineFire(Offset at, {double power = 1, double size = 1}) {
    final k = size * (0.7 + power * 0.8);
    // Hot white-yellow core at the nozzle.
    _add(_Particle(
      kind: _Kind.glow, x: at.dx + _rand(-2, 2), y: at.dy,
      vx: _rand(-10, 10), vy: _rand(60, 120),
      life: _rand(0.08, 0.14),
      size0: _rand(10, 14) * k, size1: 4 * k,
      c0: const Color(0xFFFFF6D0), c1: const Color(0x00FFC040),
    ));
    // Fire tongues: yellow -> orange -> deep red, licking backwards.
    final n = 2 + (power * 2).round();
    for (int i = 0; i < n; i++) {
      final yellow = _rnd.nextDouble() < 0.4;
      _add(_Particle(
        kind: _Kind.glow,
        x: at.dx + _rand(-5, 5) * k, y: at.dy + _rand(0, 6),
        vx: _rand(-28, 28) * k, vy: _rand(150, 300) * (0.8 + power * 0.5),
        life: _rand(0.22, 0.42) * (0.8 + power * 0.5), drag: 0.95,
        size0: _rand(9, 15) * k, size1: _rand(18, 30) * k,
        c0: yellow ? const Color(0xF0FFD25A) : const Color(0xF0FF7A1E),
        c1: const Color(0x00B01400),
      ));
    }
    // Flying embers.
    if (_rnd.nextDouble() < 0.5 + power * 0.4) {
      final a = pi / 2 + _rand(-0.9, 0.9);
      final sp = _rand(120, 320);
      _add(_Particle(
        kind: _Kind.spark, x: at.dx, y: at.dy,
        vx: cos(a) * sp, vy: sin(a) * sp,
        life: _rand(0.25, 0.55), drag: 0.93,
        size0: 2.6, size1: 0.8,
        c0: const Color(0xFFFFE9A0), c1: const Color(0x00FF4A00),
        stretch: 0.045,
      ));
    }
    // Thick black-grey smoke rolling off the fire.
    if (_rnd.nextDouble() < 0.35 + power * 0.45) {
      _add(_Particle(
        kind: _Kind.smoke,
        x: at.dx + _rand(-6, 6), y: at.dy + _rand(14, 26) * k,
        vx: _rand(-22, 22), vy: _rand(110, 190),
        life: _rand(0.9, 1.5), drag: 0.96,
        size0: _rand(10, 15) * k, size1: _rand(38, 60) * k,
        rot: _rnd.nextDouble() * pi * 2, vrot: _rand(-1.2, 1.2),
        c0: const Color(0xC8463E3C), c1: const Color(0x00202024),
      ));
    }
  }

  /// A small grey smoke puff, e.g. when an engine dies.
  void engineSmoke(Offset at, {double scale = 1}) {
    _add(_Particle(
      kind: _Kind.smoke, x: at.dx + _rand(-3, 3), y: at.dy,
      vx: _rand(-14, 14), vy: _rand(20, 45),
      life: _rand(0.9, 1.5), drag: 0.95,
      size0: _rand(5, 8) * scale, size1: _rand(20, 30) * scale,
      rot: _rnd.nextDouble() * pi * 2, vrot: _rand(-1, 1),
      c0: const Color(0xB8B4B8C4), c1: const Color(0x00606070),
    ));
  }

  // ───────────────────────────── Rendering ────────────────────────────────

  void _emitParticles(VfxBatch b) {
    for (final p in _parts) {
      if (p.age < p.delay || p.kind == _Kind.spark || p.kind == _Kind.debris) {
        continue;
      }
      final t = ((p.age - p.delay) / p.life).clamp(0.0, 1.0);
      final size = p.size0 + (p.size1 - p.size0) * t;
      final c = Color.lerp(p.c0, p.c1, t)!;
      if (p.kind == _Kind.glow) {
        b.glow(p.x, p.y, size, c);
      } else {
        b.smoke(p.x, p.y, size, p.rot, c);
      }
    }
  }

  final Paint _sparkPaint = Paint()
    ..blendMode = BlendMode.plus
    ..strokeCap = StrokeCap.round;
  final Paint _debrisPaint = Paint();
  final Paint _ringPaint = Paint()
    ..style = PaintingStyle.stroke
    ..blendMode = BlendMode.plus
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5);

  void _drawDebris(Canvas canvas) {
    for (final p in _parts) {
      if (p.kind != _Kind.debris || p.age < p.delay) continue;
      final t = ((p.age - p.delay) / p.life).clamp(0.0, 1.0);
      final size = p.size0 + (p.size1 - p.size0) * t;
      _debrisPaint.color = Color.lerp(p.c0, p.c1, t)!;
      canvas.save();
      canvas.translate(p.x, p.y);
      canvas.rotate(p.rot);
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: size * 1.6, height: size),
        _debrisPaint,
      );
      canvas.restore();
    }
  }

  void _drawSparksAndRings(Canvas canvas, VfxBatch emberGlow) {
    for (final p in _parts) {
      if (p.age < p.delay) continue;
      final t = ((p.age - p.delay) / p.life).clamp(0.0, 1.0);
      if (p.kind == _Kind.spark) {
        final c = Color.lerp(p.c0, p.c1, t)!;
        final w = p.size0 + (p.size1 - p.size0) * t;
        _sparkPaint
          ..color = c
          ..strokeWidth = w;
        canvas.drawLine(
          Offset(p.x, p.y),
          Offset(p.x - p.vx * p.stretch, p.y - p.vy * p.stretch),
          _sparkPaint,
        );
      } else if (p.kind == _Kind.debris) {
        // Hot rim glow on debris while it is still burning.
        final heat = (1.0 - t * 1.6).clamp(0.0, 1.0);
        if (heat > 0) {
          emberGlow.glow(
            p.x,
            p.y,
            p.size0 * 2.2,
            const Color(0xFFFF7A20).withValues(alpha: 0.6 * heat),
          );
        }
      }
    }
    for (final r in _rings) {
      final t = (r.age / r.life).clamp(0.0, 1.0);
      final eased = 1 - pow(1 - t, 3).toDouble();
      _ringPaint
        ..color = r.color.withValues(alpha: r.color.a * (1 - t))
        ..strokeWidth = r.width * (1 - t * 0.6);
      canvas.drawCircle(
        Offset(r.x, r.y),
        r.r0 + (r.r1 - r.r0) * eased,
        _ringPaint,
      );
    }
  }
}

/// Paints one VFX layer. Use two instances: `under: true` below the game
/// sprites and `under: false` above them.
class VfxPainter extends CustomPainter {
  final VfxSystem system;
  final bool under;

  VfxPainter(this.system, {required this.under}) : super(repaint: system);

  @override
  void paint(Canvas canvas, Size size) {
    if (!VfxTextures.ready) return;
    final batch = VfxBatch();
    if (under) {
      system.underBuilder?.call(batch);
      batch.flushNormal(canvas);
      batch.flushAdditive(canvas);
      return;
    }
    system._emitParticles(batch);
    system.overBuilder?.call(batch);
    batch.flushNormal(canvas);
    system._drawDebris(canvas);
    final embers = VfxBatch();
    system._drawSparksAndRings(canvas, embers);
    batch.flushAdditive(canvas);
    embers.flushAdditive(canvas);
    system.overPainter?.call(canvas);
  }

  @override
  bool shouldRepaint(covariant VfxPainter oldDelegate) =>
      oldDelegate.system != system || oldDelegate.under != under;
}
