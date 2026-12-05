part of 'game_screen.dart';

// ─── Fleeing ace ships and the flame laser ────────────────────────────────
//
// Ace ships fly in from behind the player, pass by and race ahead. Then
// they weave around the upper screen trying to dodge our fire, and after a
// while they escape off the top. Hits show damage numbers; a damaged ship
// trails smoke and, when badly hurt, fire.
//
// Flame laser (weapon card level 3+): a red-yellow burning beam from the
// ship's nose that sweeps from right to left and burns what it touches.

class _AceShip {
  final int tier; // 0 small, 1 medium, 2 heavy
  Offset pos; // centre, px
  Offset vel = Offset.zero;
  final double maxHp;
  double hp;
  double age = 0;
  bool entering = true;
  bool escaping = false;
  double retargetIn = 0;
  Offset goal = Offset.zero;
  double flashUntil = -1;
  double fxAcc = 0;
  _AceShip(this.tier, this.pos, this.maxHp) : hp = maxHp;

  double get width => const [74.0, 94.0, 110.0][tier];
  double get height => width * const [427 / 320, 375 / 320, 346 / 320][tier];
  String get asset => 'assets/images/enemies-ace/ace_${tier + 1}.png';
  double get maxSpeed => const [7.5, 6.0, 4.6][tier];
  int get reward => const [60, 120, 220][tier];
}

final Paint _beamPaint = Paint()
  ..style = PaintingStyle.stroke
  ..strokeCap = StrokeCap.round;
final Paint _beamGlowPaint = Paint()
  ..style = PaintingStyle.stroke
  ..strokeCap = StrokeCap.round
  ..blendMode = BlendMode.plus
  ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9);

extension _GameScreenAceExt on _GameScreenState {
  // ── Ace ships ──────────────────────────────────────────────────────────

  void _updateAce(Random random) {
    final W = _screenSize.width;
    final H = _screenSize.height;
    if (W <= 0) return;
    final calm =
        !_preRun &&
        !_isEnding &&
        !_podDead &&
        _weaponLevel >= 1 &&
        !_preBossCleanup &&
        _bossPhase == BossPhase.inactive;

    // Spawn timer.
    if (_ace == null && calm) {
      _aceTimer -= 0.016;
      if (_aceTimer <= 0) {
        final tier = random.nextInt(3);
        final lvl = _weaponLevel.clamp(1, 10);
        final hp = const [700.0, 1600.0, 3000.0][tier] * (0.6 + lvl * 0.25);
        _ace = _AceShip(
          tier,
          Offset(W * (0.25 + random.nextDouble() * 0.5), H + 90),
          hp,
        )..vel = const Offset(0, -12);
        _aceTimer = 22 + random.nextDouble() * 12;
      }
    }

    final a = _ace;
    if (a == null) return;
    if (!calm && !a.escaping) a.escaping = true;
    a.age += 0.016;

    if (a.entering) {
      // Races up past the player.
      a.vel = Offset(a.vel.dx * 0.95, -12);
      if (a.pos.dy < H * 0.5) a.entering = false;
    } else if (a.escaping || a.age > 17) {
      a.escaping = true;
      a.vel = Offset(a.vel.dx * 0.95, max(-14.0, a.vel.dy - 0.5));
    } else {
      // Evade: pick a new spot away from the player now and then, and
      // jink sideways when a laser is lined up under it.
      a.retargetIn -= 0.016;
      final playerX = W * _podPositionX + 12;
      if (a.retargetIn <= 0) {
        final awaySide = playerX < W / 2 ? 1.0 : -1.0;
        final gx =
            W / 2 + awaySide * W * (0.05 + random.nextDouble() * 0.22) +
            (random.nextDouble() - 0.5) * W * 0.2;
        // Mostly hangs around the middle of the screen; now and then it
        // dashes a bit further ahead, but never out of sight.
        final ahead = random.nextDouble() < 0.25;
        a.goal = Offset(
          gx.clamp(a.width * 0.6, W - a.width * 0.6),
          H *
              (ahead
                  ? 0.2 + random.nextDouble() * 0.08
                  : 0.3 + random.nextDouble() * 0.2),
        );
        a.retargetIn = 0.7 + random.nextDouble() * 0.9;
      }
      for (final b in _bullets) {
        final bp = Offset(W * b.xPosition, H * b.yPosition);
        if (bp.dy > a.pos.dy &&
            bp.dy - a.pos.dy < 220 &&
            (bp.dx - a.pos.dx).abs() < a.width * 0.45) {
          final dodge = bp.dx < a.pos.dx ? 1.0 : -1.0;
          a.goal = Offset(
            (a.pos.dx + dodge * a.width * 1.4).clamp(
              a.width * 0.6,
              W - a.width * 0.6,
            ),
            a.goal.dy,
          );
          break;
        }
      }
      final want = (a.goal - a.pos) * 0.06;
      var v = Offset.lerp(a.vel, want, 0.12)!;
      if (v.distance > a.maxSpeed) v = v / v.distance * a.maxSpeed;
      a.vel = v;
    }
    a.pos += a.vel;

    // Gone off the top: it escaped.
    if (a.pos.dy < -a.height) {
      _setState_(() => _ace = null);
      return;
    }

    // Our bullets.
    final hitList = <Bullet>[];
    for (final b in _bullets) {
      final bp = Offset(W * b.xPosition, H * b.yPosition);
      if ((bp.dx - a.pos.dx).abs() < a.width * 0.42 &&
          (bp.dy - a.pos.dy).abs() < a.height * 0.4) {
        hitList.add(b);
        _vfx.hit(bp, _bulletColor(b.type));
        _damageAce(b.damage.toDouble(), bp, crit: b.isCrit);
        if (b.type == 'chain') _chainZap(bp, b.damage, a);
        if (_ace == null) break;
      }
    }
    if (hitList.isNotEmpty) {
      _setState_(() => _bullets.removeWhere(hitList.contains));
    }
    if (_ace == null) return;

    // Damage effects: below 75% HP the engines catch fire and burn
    // harder as the ship gets weaker; badly hurt ships also get small
    // explosions popping on the hull.
    final frac = a.hp / a.maxHp;
    if (frac < 0.75) {
      final power = ((0.75 - frac) / 0.75).clamp(0.0, 1.0);
      final w = a.width;
      final tailY = a.pos.dy + a.height * 0.40;
      final size = 0.8 + a.tier * 0.25;
      // Centre engine always burns; side engines join as damage grows.
      _vfx.engineFire(Offset(a.pos.dx, tailY), power: power, size: size);
      if (power > 0.3) {
        _vfx.engineFire(Offset(a.pos.dx - w * 0.2, tailY - 4),
            power: power, size: size * 0.8);
      }
      if (power > 0.55) {
        _vfx.engineFire(Offset(a.pos.dx + w * 0.2, tailY - 4),
            power: power, size: size * 0.8);
      }
      // Smoke leaking from the hull.
      a.fxAcc += 0.016;
      final every = frac < 0.35 ? 0.05 : 0.1;
      while (a.fxAcc >= every) {
        a.fxAcc -= every;
        final spot =
            a.pos +
            Offset(
              (random.nextDouble() - 0.5) * w * 0.6,
              a.height * (random.nextDouble() * 0.3 - 0.1),
            );
        _vfx.engineSmoke(spot, scale: 1.4 + power);
        if (frac < 0.35 && random.nextDouble() < 0.25) {
          _vfx.explosion(spot, scale: 0.35);
        }
      }
    }
  }

  void _damageAce(double dmg, Offset at, {bool crit = false}) {
    final a = _ace;
    if (a == null) return;
    a.hp -= dmg;
    a.flashUntil = _vfx.time + 0.07;
    _showFloatingText(at.dx, at.dy, '-${dmg.round()}', isCrit: crit);
    // Burst of fire and smoke from the hit spot.
    _vfx.thruster(at, const Color(0xFFFF8A2A), strength: 0.8);
    _vfx.engineSmoke(at, scale: 1.4);
    if (a.hp <= 0) {
      final c = a.pos;
      _vfx.explosion(c, scale: 1.6 + a.tier * 0.4);
      _maybeDropHeal(c, 0.6); // aces usually leave a heal behind
      Future.delayed(const Duration(milliseconds: 140), () {
        if (mounted) _vfx.explosion(c.translate(-18, 12), scale: 0.9);
      });
      Future.delayed(const Duration(milliseconds: 280), () {
        if (mounted) _vfx.explosion(c.translate(16, -10), scale: 0.8);
      });
      _shakeScreen(8.0);
      HapticService.strongVibration();
      AudioService().playSound('achievement');
      final reward = (a.reward * _cards.coinMultiplier).round();
      _setState_(() {
        _coins += reward;
        _ace = null;
      });
      _showFloatingText(c.dx, c.dy - 30, '+$reward');
    }
  }

  Widget _buildAce() {
    final a = _ace!;
    final flash = _vfx.time < a.flashUntil;
    final frac = (a.hp / a.maxHp).clamp(0.0, 1.0);
    return Positioned(
      left: a.pos.dx - a.width / 2,
      top: a.pos.dy - a.height / 2 - 12,
      child: IgnorePointer(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: a.width * 0.7,
              height: 5,
              margin: const EdgeInsets.only(bottom: 7),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(3),
                border: Border.all(color: Colors.white24, width: 0.6),
              ),
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: frac,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(3),
                    color: Color.lerp(
                      const Color(0xFFFF3B3B),
                      const Color(0xFFFFC23A),
                      frac,
                    ),
                  ),
                ),
              ),
            ),
            Transform.rotate(
              angle: (a.vel.dx * 0.035).clamp(-0.35, 0.35),
              child: ColorFiltered(
                colorFilter: ColorFilter.mode(
                  flash ? const Color(0xB0FFFFFF) : const Color(0x00000000),
                  BlendMode.srcATop,
                ),
                child: Image.asset(
                  a.asset,
                  width: a.width,
                  height: a.height,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.medium,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Flame laser ────────────────────────────────────────────────────────

  static const double _beamDuration = 1.8;

  /// Beam origin (ship nose) and current direction.
  (Offset, Offset) _beamRay() {
    final t = (_beamT / _beamDuration).clamp(0.0, 1.0);
    // Sweep from right (+) to left (-).
    final ang = 0.95 - 1.9 * Curves.easeInOut.transform(t);
    final origin = _podCenter().translate(0, -_shipWidth * 0.5);
    return (origin, Offset(sin(ang), -cos(ang)));
  }

  void _updateFlameBeam(Random random) {
    final lvl = _stormLevel;
    final allowed =
        lvl >= 3 &&
        !_preRun &&
        !_isEnding &&
        !_podDead &&
        !_introActive &&
        _bossPhase != BossPhase.entering &&
        _bossPhase != BossPhase.dialogue &&
        _bossPhase != BossPhase.fightEntry;
    if (!allowed) {
      _beamT = -1;
      return;
    }
    if (_beamT < 0) {
      _beamCooldown -= 0.016;
      if (_beamCooldown <= 0) {
        _beamT = 0;
        _beamBurn.clear();
      }
      return;
    }
    _beamT += 0.016;
    if (_beamT >= _beamDuration) {
      _beamT = -1;
      _beamCooldown = lvl >= 5
          ? 4.0
          : lvl >= 4
          ? 5.0
          : 6.0;
      return;
    }

    final (o, d) = _beamRay();
    final len = _screenSize.height * 1.3;
    // Fire embers along the beam.
    for (int i = 0; i < 3; i++) {
      final p = o + d * (random.nextDouble() * len * 0.8);
      if (_onScreen(p)) {
        _vfx.thruster(p, const Color(0xFFFF7A1E), strength: 0.5);
      }
    }

    double distToBeam(Offset p) {
      final rel = p - o;
      final along = rel.dx * d.dx + rel.dy * d.dy;
      if (along < 0 || along > len) return double.infinity;
      final px = o + d * along;
      return (p - px).distance;
    }

    final dmg = (_calcBulletDamage().damage * 0.9).round();
    void burn(Object key, Offset p, void Function() apply) {
      final next = _beamBurn[key] ?? 0;
      if (_vfx.time < next) return;
      _beamBurn[key] = _vfx.time + 0.12;
      _vfx.hit(p, const Color(0xFFFF8A1E));
      apply();
    }

    for (final t in _threats()) {
      if (distToBeam(t.$2) > 30) continue;
      final obj = t.$1;
      burn(obj, t.$2, () {
        if (obj is FallingObject) {
          obj.hitPoints -= 1;
          _showFloatingText(t.$2.dx, t.$2.dy, '-$dmg');
          if (obj.hitPoints <= 0) _destroyRock(obj, random);
        } else if (obj is FormationEnemy) {
          _showFloatingText(t.$2.dx, t.$2.dy, '-$dmg');
          _damageEnemy(obj, dmg);
        } else {
          _smashThreat(obj, dmg, random);
        }
      });
    }
    final a = _ace;
    if (a != null && distToBeam(a.pos) < a.width * 0.45) {
      burn(a, a.pos, () => _damageAce(dmg.toDouble(), a.pos));
    }
    if (_bossPhase == BossPhase.fighting) {
      final bc = Offset(
        _bossX * _screenSize.width,
        _bossY * _screenSize.height + _GameScreenState._bossHeight / 2,
      );
      if (distToBeam(bc) < _GameScreenState._bossWidth * 0.45) {
        burn('boss', bc, () {
          _bossHP = max(0, _bossHP - dmg);
          _showFloatingText(bc.dx, bc.dy, '-$dmg');
          _triggerBossHitFlash();
        });
      }
    }
  }

  void _drawFlameBeam(Canvas canvas) {
    if (_beamT < 0) return;
    final (o, d) = _beamRay();
    final end = o + d * (_screenSize.height * 1.3);
    final t = _vfx.time;
    // Grow in quickly and fade out at the end of the sweep.
    final k =
        (min(_beamT / 0.15, (_beamDuration - _beamT) / 0.2)).clamp(0.0, 1.0);
    final flick = 0.85 + 0.15 * sin(t * 53) + 0.08 * sin(t * 97);
    final w = 16 * k * flick;
    _beamGlowPaint
      ..color = const Color(0xFFFF2A0A).withValues(alpha: 0.75 * k)
      ..strokeWidth = w * 2.6;
    canvas.drawLine(o, end, _beamGlowPaint);
    _beamPaint
      ..color = const Color(0xFFFF3B12).withValues(alpha: 0.9 * k)
      ..strokeWidth = w * 1.3;
    canvas.drawLine(o, end, _beamPaint);
    _beamPaint
      ..color = const Color(0xFFFF9A1E).withValues(alpha: k)
      ..strokeWidth = w * 0.8;
    canvas.drawLine(o, end, _beamPaint);
    _beamPaint
      ..color = const Color(0xFFFFE45A).withValues(alpha: k)
      ..strokeWidth = w * 0.42;
    canvas.drawLine(o, end, _beamPaint);
    _beamPaint
      ..color = Colors.white.withValues(alpha: 0.9 * k)
      ..strokeWidth = max(1.0, w * 0.15);
    canvas.drawLine(o, end, _beamPaint);
    // Hot glow at the emitter.
    _beamGlowPaint
      ..color = const Color(0xFFFFC23A).withValues(alpha: 0.9 * k)
      ..strokeWidth = 18 * k;
    canvas.drawCircle(o, 6 * k, _beamGlowPaint);
  }
}
