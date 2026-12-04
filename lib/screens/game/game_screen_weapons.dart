part of 'game_screen.dart';

// ─── Laser weapons, energy shield and on-screen move arrows ───────────────
//
// Lasers are thin, fast, glowing bolts fired from the ship's wing cannons.
// The weapon upgrade level (1..10) decides the look and the firing pattern:
// One bolt per shot; the wings take turns (right, then left, ...).
// Higher levels: thicker, faster, brighter bolts and a shorter gap
// (L1-2 red, L3-5 red-orange, L6-9 hot orange, L10 heavy pink-red).
// Enemy ships fire green bolts from alternating wings.

final Paint _laserGlowPaint = Paint()
  ..style = PaintingStyle.stroke
  ..strokeCap = StrokeCap.round
  ..blendMode = BlendMode.plus;
final Paint _laserPaint = Paint()
  ..style = PaintingStyle.stroke
  ..strokeCap = StrokeCap.round;
final Paint _shieldFillPaint = Paint();
final Paint _shieldLinePaint = Paint()
  ..style = PaintingStyle.stroke
  ..strokeCap = StrokeCap.round;
final Paint _shieldGlowPaint = Paint()
  ..style = PaintingStyle.stroke
  ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);

/// Hexagon lattice (centred on the origin) used for the shield's surface.
final Path _shieldHexPath = () {
  final path = Path();
  const s = 8.5; // hexagon radius
  final w = sqrt(3) * s;
  for (int row = -9; row <= 9; row++) {
    for (int col = -8; col <= 8; col++) {
      final cx = col * w + (row.isOdd ? w / 2 : 0);
      final cy = row * s * 1.5;
      if (cx * cx + cy * cy > 70 * 70) continue;
      for (int k = 0; k <= 6; k++) {
        final a = pi / 6 + k * pi / 3;
        final x = cx + s * cos(a);
        final y = cy + s * sin(a);
        if (k == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
    }
  }
  return path;
}();

/// Visual style of one laser bolt.
class _LaserStyle {
  final Color color;
  final double width;
  final double length;
  const _LaserStyle(this.color, this.width, this.length);
}

extension _GameScreenWeaponsExt on _GameScreenState {
  // ── Ship geometry ──────────────────────────────────────────────────────

  /// On-screen width of the player's ship sprite.
  double get _shipWidth => _usesWarship ? PodWidgetWarship.width : 56.0;

  /// Radius of the energy shield bubble around the ship.
  double get _shieldRadius => _shipWidth * 0.7;

  // ── Laser styles ───────────────────────────────────────────────────────

  static const _enemyLaser = _LaserStyle(Color(0xFF3DFF6E), 2.4, 22);
  static const _bossLaser = _LaserStyle(Color(0xFF3DFF6E), 3.4, 34);

  _LaserStyle _laserStyle(String type) {
    switch (type) {
      case 'laser2':
        return const _LaserStyle(Color(0xFFFF4A2A), 2.7, 30);
      case 'laser3':
        return const _LaserStyle(Color(0xFFFF5A1F), 3.1, 34);
      case 'laser4':
        return const _LaserStyle(Color(0xFFFF2E8A), 4.4, 44);
      case 'chain':
        return const _LaserStyle(Color(0xFF4DF3FF), 5.0, 50);
      case 'green':
        return const _LaserStyle(Color(0xFF2EFF7A), 2.4, 26);
      case 'red':
        return const _LaserStyle(Color(0xFFFF2E3E), 2.6, 34);
      case 'purple':
        return const _LaserStyle(Color(0xFFB04DFF), 2.4, 28);
      case 'orange':
        return const _LaserStyle(Color(0xFFFF8A1E), 2.4, 28);
      default: // laser1
        return const _LaserStyle(Color(0xFFFF2B2B), 2.2, 24);
    }
  }

  // ── Firing ─────────────────────────────────────────────────────────────

  void _tryFire() {
    final bool bossDialoguePause =
        _bossPhase == BossPhase.entering ||
        _bossPhase == BossPhase.dialogue ||
        _bossPhase == BossPhase.fightEntry;
    if (_weaponLevel < 1 ||
        _isEnding ||
        _preRun ||
        bossDialoguePause ||
        _podDead ||
        _introActive ||
        _screenSize.isEmpty) {
      return;
    }

    final lvl = _weaponLevel.clamp(1, 10);
    // Time-based fire rate: higher weapon levels fire faster.
    final intervalMs = lvl >= 9
        ? 150
        : lvl >= 6
        ? 175
        : lvl >= 3
        ? 200
        : 230;
    final now = _fireClock.elapsedMilliseconds;
    if (now - _lastFireFrame < intervalMs) return;
    _lastFireFrame = now;

    final W = _screenSize.width;
    final H = _screenSize.height;
    final sw = _shipWidth;
    final cx = W * _podPositionX + 12;
    final cy = H - 114 + _introLift;
    double nx(double px) => px / W;
    double ny(double py) => py / H;

    final wingDx = sw * 0.40;
    final wingY = ny(cy - sw * 0.04);

    final String type = lvl >= 10
        ? 'laser4'
        : lvl >= 6
        ? 'laser3'
        : lvl >= 3
        ? 'laser2'
        : 'laser1';
    final double speed = lvl >= 10
        ? 0.028
        : lvl >= 6
        ? 0.026
        : lvl >= 3
        ? 0.024
        : 0.022;

    final (:int damage, :bool isCrit) = _calcBulletDamage();

    final shots = <Bullet>[];
    final rng = Random();
    void shot(double px, double y, int dmg, {String? t, double? sp}) {
      shots.add(
        Bullet(
          lengthScale: 0.7 + rng.nextDouble() * 0.6,
          xPosition: nx(px),
          yPosition: y,
          speed: sp ?? speed,
          type: t ?? type,
          damage: dmg,
          isCrit: isCrit,
        ),
      );
    }

    // Exactly one bolt per shot; the wings take turns: right, left,
    // right... Upgrades make the bolt stronger, faster and brighter and
    // shorten the gap between shots.
    _lastFiredLeft = !_lastFiredLeft;
    final side = _lastFiredLeft ? -1.0 : 1.0;
    shot(cx + side * wingDx, wingY, damage);

    // Weapon upgrade card: chain laser from the nose (own cooldown).
    _tryFireChainLaser(cx, cy, damage, isCrit);

    _setState_(() => _bullets.addAll(shots));
    for (final b in shots) {
      _vfx.muzzleBlast(
        Offset(W * b.xPosition, H * b.yPosition),
        _laserStyle(b.type).color,
      );
    }
  }

  // ── Drawing ────────────────────────────────────────────────────────────

  /// Draws one glowing laser bolt from [head] back to [tail].
  void _drawLaser(
    Canvas canvas,
    Offset head,
    Offset tail,
    Color color,
    double width, {
    bool crit = false,
  }) {
    _laserGlowPaint
      ..color = color.withValues(alpha: crit ? 0.75 : 0.5)
      ..strokeWidth = width * 3.4
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, width * 1.3);
    canvas.drawLine(head, tail, _laserGlowPaint);
    _laserPaint
      ..color = color
      ..strokeWidth = width;
    canvas.drawLine(head, tail, _laserPaint);
    _laserPaint
      ..color = Color.lerp(color, Colors.white, crit ? 0.95 : 0.8)!
      ..strokeWidth = max(1.0, width * 0.45);
    canvas.drawLine(head, Offset.lerp(head, tail, 0.85)!, _laserPaint);
  }

  /// Canvas layer on top of all sprites: lasers and the energy shield.
  void _paintOverCanvas(Canvas canvas) {
    final size = _screenSize;
    if (size.isEmpty) return;

    // Player lasers (moving up: tail below the head).
    for (final b in _bullets) {
      final st = _laserStyle(b.type);
      final head = Offset(size.width * b.xPosition, size.height * b.yPosition);
      final len = st.length * b.lengthScale * (b.isCrit ? 1.2 : 1.0);
      _drawLaser(
        canvas,
        head,
        head.translate(0, len),
        st.color,
        st.width * (b.isCrit ? 1.2 : 1.0),
        crit: b.isCrit,
      );
    }

    // Enemy lasers (moving down: tail above the head).
    final f = _enemyFormation;
    if (f != null && f.isHighType) {
      for (final eb in f.enemyBullets) {
        final head = Offset(size.width * eb.x, size.height * eb.y);
        _drawLaser(
          canvas,
          head,
          head.translate(0, -_enemyLaser.length),
          _enemyLaser.color,
          _enemyLaser.width,
        );
      }
    }

    // Boss laser projectiles (may travel at an angle).
    if (_bossPhase != BossPhase.inactive) {
      for (final p in _bossProjectiles) {
        if (p.type != 'laser') continue;
        final head = Offset(size.width * p.x, size.height * p.y);
        final dir = Offset(p.dx * size.width, p.dy * size.height);
        final d = dir.distance;
        final back = d < 1e-6
            ? const Offset(0, -1)
            : Offset(-dir.dx / d, -dir.dy / d);
        _drawLaser(
          canvas,
          head,
          head + back * _bossLaser.length,
          _bossLaser.color,
          _bossLaser.width,
        );
      }
    }

    _drawFlameBeam(canvas);
    _drawRingBombs(canvas);
    _drawLightning(canvas);
    _paintShield(canvas);
  }

  /// Shield colour for the remaining health: cyan → amber → red.
  Color _shieldColor(double frac) {
    const cyan = Color(0xFF39D8FF);
    const amber = Color(0xFFFFB13B);
    const red = Color(0xFFFF3B3B);
    return frac > 0.5
        ? Color.lerp(amber, cyan, (frac - 0.5) * 2)!
        : Color.lerp(red, amber, frac * 2)!;
  }

  /// Animated energy barrier around the ship.
  void _paintShield(Canvas canvas) {
    final ctrl = _shieldController;
    if (ctrl == null) return;
    final t = _vfx.time;
    final up = ctrl.isAvailable && !_podDead && !_preRun;
    if (up && !_shieldWasUp) _shieldUpTime = t;
    _shieldWasUp = up;
    if (!up) return;

    final frac = ctrl.fraction;
    final color = _shieldColor(frac);
    final c = _podCenter().translate(0, -2);

    // Raise animation (pops open with a small overshoot).
    final spawn = ((t - _shieldUpTime) / 0.35).clamp(0.0, 1.0);
    final grow = Curves.easeOutBack.transform(spawn);
    // Hit reaction.
    final hitAge = t - _shieldHitTime;
    final hit = hitAge < 0.45 ? 1 - hitAge / 0.45 : 0.0;
    // Low health: the field flickers.
    double flick = 1.0;
    if (frac < 0.35) {
      final n = sin(t * 47) + sin(t * 31.7 + 0.7);
      if (n > 1.2) flick = 0.35;
    }
    final alpha = flick * (0.35 + 0.65 * spawn);
    final r =
        _shieldRadius * (0.55 + 0.45 * grow) +
        1.2 * sin(t * 3.1) +
        3.0 * hit * sin(hitAge * 55);
    final rect = Rect.fromCircle(center: c, radius: r);

    // 1. Soft inner fill, brighter at the rim.
    _shieldFillPaint.shader = RadialGradient(
      colors: [
        color.withValues(alpha: 0.0),
        color.withValues(alpha: (0.05 + 0.1 * hit) * alpha),
        color.withValues(alpha: (0.22 + 0.35 * hit) * alpha),
      ],
      stops: const [0.0, 0.72, 1.0],
    ).createShader(rect);
    canvas.drawCircle(c, r, _shieldFillPaint);

    // 2. Hexagon surface with a scanning band of light.
    canvas.save();
    canvas.clipPath(Path()..addOval(rect));
    final band = ((t * 0.55) % 1.6) - 0.3;
    double clampStop(double v) => v.clamp(0.0, 1.0);
    _shieldLinePaint
      ..strokeWidth = 0.8
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          color.withValues(alpha: (0.08 + 0.3 * hit) * alpha),
          color.withValues(alpha: (0.08 + 0.3 * hit) * alpha),
          Color.lerp(color, Colors.white, 0.5)!.withValues(alpha: 0.55 * alpha),
          color.withValues(alpha: (0.08 + 0.3 * hit) * alpha),
          color.withValues(alpha: (0.08 + 0.3 * hit) * alpha),
        ],
        stops: [
          0.0,
          clampStop(band - 0.14),
          clampStop(band),
          clampStop(band + 0.14),
          1.0,
        ],
      ).createShader(rect);
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.scale(r / _shieldRadius);
    canvas.drawPath(_shieldHexPath, _shieldLinePaint);
    canvas.restore();
    _shieldLinePaint.shader = null;

    // 3. Impact ripple where the last hit landed.
    if (hit > 0) {
      final dir = _shieldHitAt.distance < 1e-3
          ? const Offset(0, -1)
          : _shieldHitAt / _shieldHitAt.distance;
      final p = c + dir * r;
      _shieldLinePaint
        ..color = Colors.white.withValues(alpha: 0.8 * hit)
        ..strokeWidth = 2.2;
      canvas.drawCircle(p, 6 + hitAge * 90, _shieldLinePaint);
      _shieldLinePaint
        ..color = color.withValues(alpha: 0.7 * hit)
        ..strokeWidth = 1.4;
      canvas.drawCircle(p, 3 + hitAge * 55, _shieldLinePaint);
    }
    canvas.restore();

    // 4. Outer glow + crisp rim.
    _shieldGlowPaint
      ..color = color.withValues(alpha: (0.45 + 0.4 * hit) * alpha)
      ..strokeWidth = 5 + 4 * hit;
    canvas.drawCircle(c, r, _shieldGlowPaint);
    _shieldLinePaint
      ..color = Color.lerp(color, Colors.white, 0.45)!
          .withValues(alpha: (0.75 + 0.25 * hit) * alpha)
      ..strokeWidth = 1.5;
    canvas.drawCircle(c, r, _shieldLinePaint);

    // 5. Energy currents sweeping around the rim.
    for (int i = 0; i < 3; i++) {
      final dirSign = i.isOdd ? -1.0 : 1.0;
      final start = t * (1.3 + i * 0.6) * dirSign + i * 2.1;
      _shieldLinePaint
        ..color = Color.lerp(color, Colors.white, 0.7)!
            .withValues(alpha: 0.7 * alpha)
        ..strokeWidth = 2.0;
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r + 1.5),
        start,
        0.7 + 0.25 * sin(t * 2 + i),
        false,
        _shieldLinePaint,
      );
    }

    // 6. Health arc under the ship.
    const span = pi * 0.62;
    const startA = pi / 2 - span / 2;
    final hr = Rect.fromCircle(center: c, radius: r + 6);
    _shieldLinePaint
      ..color = Colors.white.withValues(alpha: 0.16 * alpha)
      ..strokeWidth = 3;
    canvas.drawArc(hr, startA, span, false, _shieldLinePaint);
    _shieldLinePaint
      ..color = color.withValues(alpha: 0.95 * alpha)
      ..strokeWidth = 3;
    final filled = span * frac;
    canvas.drawArc(hr, startA + (span - filled) / 2, filled, false,
        _shieldLinePaint);
  }

  // ── Shield damage ──────────────────────────────────────────────────────

  /// Sends [damage] to the shield. [hitPx] is where the hit came from (screen
  /// pixels). Returns true when the shield blocked the hit.
  bool _shieldTakeHit(double damage, Offset hitPx) {
    final ctrl = _shieldController;
    if (ctrl == null) return false;
    final colorBefore = _shieldColor(ctrl.fraction);
    final result = ctrl.absorb(damage);
    if (result == ShieldAbsorb.none) return false;

    final c = _podCenter();
    _shieldHitTime = _vfx.time;
    _shieldHitAt = hitPx - c;
    final d = _shieldHitAt.distance;
    final rimPoint = d < 1e-3
        ? c.translate(0, -_shieldRadius)
        : c + _shieldHitAt / d * _shieldRadius;
    _vfx.hit(rimPoint, colorBefore);

    if (result == ShieldAbsorb.broken) {
      LivesDataService.consumeShieldToday();
      _vfx.shieldBreak(c, _shieldRadius, colorBefore);
      _shakeScreen(6.0);
      HapticService.strongVibration();
      if (_cards.levelOf(CardId.shieldRegen) >= 5) {
        ctrl.grant();
      }
    } else {
      _shakeScreen(2.5);
      HapticService.lightVibration();
    }
    return true;
  }

  // ── Move arrows ────────────────────────────────────────────────────────

  /// Applies the held move arrow (call from the movement timer).
  void _applyHeldArrow() {
    if (_holdDir == 0) return;
    if (_showCardSelection || _showLevelOver || _preRun || _podDead) {
      _holdDir = 0;
      return;
    }
    if (_introActive) return;
    _targetPodX = (_podPositionX + _holdDir * 0.08).clamp(0.05, 0.95);
    _targetTilt = -_holdDir * 0.22;
    _tryFire();
  }

  Widget _buildMoveArrow(int dir) {
    final pressed = _holdDir == dir;
    const accent = Color(0xFF39D8FF);
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (_) {
        _uiTouched = true;
        _setState_(() => _holdDir = dir);
      },
      onPointerUp: (_) {
        if (_holdDir == dir) _setState_(() => _holdDir = 0);
      },
      onPointerCancel: (_) {
        if (_holdDir == dir) _setState_(() => _holdDir = 0);
      },
      child: AnimatedScale(
        duration: const Duration(milliseconds: 90),
        scale: pressed ? 0.9 : 1.0,
        child: Container(
          width: 62,
          height: 62,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                accent.withValues(alpha: pressed ? 0.45 : 0.16),
                const Color(0xFF05122A).withValues(alpha: 0.7),
              ],
            ),
            border: Border.all(
              color: accent.withValues(alpha: pressed ? 1.0 : 0.6),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: accent.withValues(alpha: pressed ? 0.7 : 0.3),
                blurRadius: pressed ? 18 : 10,
              ),
            ],
          ),
          child: Icon(
            dir < 0 ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
            size: 46,
            color: Colors.white.withValues(alpha: pressed ? 1.0 : 0.85),
            shadows: const [Shadow(color: accent, blurRadius: 10)],
          ),
        ),
      ),
    );
  }

  // ── Homing rockets ─────────────────────────────────────────────────────

  /// Picks what the rocket chases: the nearest dangerous rock or enemy ship
  /// above it. Returns its position in screen pixels, or null.
  Offset? _rocketTarget(Offset from) {
    final W = _screenSize.width;
    final H = _screenSize.height;
    Offset? best;
    double bestD = double.infinity;
    void consider(Offset p) {
      if (p.dy < H * 0.05 || p.dy > from.dy - 20) return;
      final d = (p - from).distanceSquared;
      if (d < bestD) {
        bestD = d;
        best = p;
      }
    }

    for (final o in _fallingObjects) {
      final path = o.assetPath;
      final danger =
          path.endsWith('rock.png') || path.contains('stationdamaged');
      if (!danger) continue;
      consider(_objCenterPx(o));
    }
    final f = _enemyFormation;
    if (f != null && f.isActive) {
      for (final e in f.enemies) {
        if (e.isAlive) consider(Offset(W * e.x, H * e.y));
      }
    }
    final ace = _ace;
    if (ace != null) consider(ace.pos);
    return best;
  }

  /// Moves a rocket one frame along a curving, homing path. Returns true
  /// when it should explode.
  bool _steerRocket(Rocket r) {
    final W = _screenSize.width;
    final H = _screenSize.height;
    if (W <= 0) return true;
    r.age++;
    final pos = Offset(W * r.xPosition, H * r.yPosition);
    final target = _rocketTarget(pos);
    final goal = target ?? Offset(pos.dx, H * r.targetY - 40);

    // Turn toward the goal with a limited turn rate, so the path curves.
    final desired = atan2(goal.dx - pos.dx, -(goal.dy - pos.dy));
    var diff = desired - r.angle;
    while (diff > pi) {
      diff -= 2 * pi;
    }
    while (diff < -pi) {
      diff += 2 * pi;
    }
    final turn = r.age < 10 ? 0.025 : 0.075;
    r.angle += diff.clamp(-turn, turn);
    // A little weave while flying.
    final wobble = 0.05 * sin(r.age * 0.25 + r.wobblePhase);
    r.speed = min(9.0, r.speed + 0.18);
    final a = r.angle + wobble;
    r.xPosition += sin(a) * r.speed / W;
    r.yPosition -= cos(a) * r.speed / H;

    final now = Offset(W * r.xPosition, H * r.yPosition);
    if (target != null && (target - now).distance < 22) return true;
    if (target == null && r.yPosition <= r.targetY) return true;
    if (r.age > 240) return true; // ~4 s safety fuse
    if (r.xPosition < -0.05 ||
        r.xPosition > 1.05 ||
        r.yPosition < -0.05) {
      return true;
    }
    return false;
  }

  /// Exhaust point behind a rocket, in screen pixels.
  Offset _rocketTail(Rocket r) {
    final c = Offset(
      _screenSize.width * r.xPosition,
      _screenSize.height * r.yPosition,
    );
    return c + Offset(-sin(r.angle), cos(r.angle)) * 24;
  }
}

extension _GameScreenIntroExt on _GameScreenState {
  /// 0..1 progress of the run-start fly-in.
  double get _introProgress =>
      ((_vfx.time - _introStart) / _GameScreenState._introDuration).clamp(
        0.0,
        1.0,
      );

  /// True while the ship is still flying in (controls are locked).
  bool get _introActive => !_preRun && _introProgress < 1.0;

  /// How far (px) the ship is pushed down below its normal place: fully off
  /// screen before the run starts, easing to 0 during the fly-in.
  double get _introLift {
    if (_preRun) return 320;
    final t = Curves.easeOutCubic.transform(_introProgress);
    return 320 * (1 - t);
  }
}
