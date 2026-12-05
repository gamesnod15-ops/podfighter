part of 'game_screen.dart';

// ─── Special weapons and the guard drone ──────────────────────────────────
//
// Weapon upgrade card ("Silah Fırtınası"):
//   L1   Chain laser: a heavy cyan bolt from the nose. Whatever it hits is
//        destroyed and lightning jumps to the nearest 2 targets around it.
//   L2+  Ring bombs: glowing ring bombs thrown outward from the ship's
//        centre, each with its own speed, size and blast power.
//   L3-5 More chain jumps, more and stronger bombs.
//
// Guard drone (drone card): a small drone circles the ship. After 5 s (or
// at once when something dangerous gets close) it dives into the nearest
// threat — rock, enemy ship or boss missile — and explodes. A new drone
// launches a few seconds later.

class _LightningArc {
  final Offset a;
  final Offset b;
  final double t0;
  final int seed;
  _LightningArc(this.a, this.b, this.t0, this.seed);
}

class _RingBomb {
  Offset pos;
  Offset vel; // px per frame
  final double size; // ring radius (px)
  final double blast; // blast radius (px)
  final double fuse; // seconds
  final Color color;
  double age = 0;
  _RingBomb(this.pos, this.vel, this.size, this.blast, this.fuse, this.color);
}

class _GuardDrone {
  Offset pos;
  Offset vel = Offset.zero;
  final double phase;
  double orbitTime = 0;
  bool attacking = false;
  Object? target;
  _GuardDrone(this.pos, this.phase);
}

final Paint _arcGlowPaint = Paint()
  ..style = PaintingStyle.stroke
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round
  ..blendMode = BlendMode.plus
  ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
final Paint _arcPaint = Paint()
  ..style = PaintingStyle.stroke
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;
final Paint _bombPaint = Paint()..style = PaintingStyle.stroke;
final Paint _bombGlowPaint = Paint()
  ..style = PaintingStyle.stroke
  ..blendMode = BlendMode.plus
  ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
final Paint _bombCorePaint = Paint()..blendMode = BlendMode.plus;

extension _GameScreenSpecialsExt on _GameScreenState {
  int get _stormLevel => _cards.has(CardId.weaponStorm)
      ? _cards.levelOf(CardId.weaponStorm)
      : 0;

  bool _isDangerObj(FallingObject o) {
    final p = o.assetPath;
    return p.endsWith('gray-rock.png') ||
        p.endsWith('rock.png') ||
        p.contains('spacestationdamaged') ||
        p.contains('stationdamaged');
  }

  bool _onScreen(Offset p) =>
      p.dx > -20 &&
      p.dx < _screenSize.width + 20 &&
      p.dy > 10 &&
      p.dy < _screenSize.height;

  // ── Shared damage helpers ──────────────────────────────────────────────

  /// Destroys a dangerous rock: explosion, coin reward, respawn at the top.
  void _destroyRock(FallingObject obj, Random random) {
    AudioService().playSound('achievement');
    _explodeObject(obj);
    _maybeDropHeal(_objCenterPx(obj), 0.10);
    final reward = obj.maxHitPoints > 1
        ? obj.maxHitPoints
        : 3 + random.nextInt(3);
    final c = _objCenterPx(obj);
    _setState_(() => _coins += reward);
    _showFloatingText(c.dx, c.dy, '+$reward');
    obj.yPosition = -0.3;
    obj.xPosition = _safeRandomX(random);
    obj.rotationSpeed =
        (0.01 + random.nextDouble() * 0.04) * (random.nextBool() ? 1 : -1);
    const rocks = [
      'assets/images/level-assets/gray-rock.png',
      'assets/images/level-assets/rock.png',
    ];
    obj.assetPath = rocks[random.nextInt(rocks.length)];
    final hp = _getMaxHitPoints(random);
    obj.hitPoints = hp;
    obj.maxHitPoints = hp;
  }

  /// Damages an enemy ship; explodes it when it dies.
  void _damageEnemy(FormationEnemy e, int dmg) {
    if (!e.isAlive) return;
    e.takeDamage(dmg);
    if (!e.isAlive) {
      _spawnRockExplosion(e.x, e.y, scale: 1.15);
      _maybeDropHeal(
        Offset(_screenSize.width * e.x, _screenSize.height * e.y),
        0.15,
      );
      _setState_(() => _coins += 5);
    }
  }

  /// Everything dangerous on screen, with its centre in screen pixels.
  List<(Object, Offset)> _threats() {
    final W = _screenSize.width;
    final H = _screenSize.height;
    final out = <(Object, Offset)>[];
    for (final o in _fallingObjects) {
      if (!_isDangerObj(o)) continue;
      final c = _objCenterPx(o);
      if (_onScreen(c)) out.add((o, c));
    }
    final f = _enemyFormation;
    if (f != null && f.isActive) {
      for (final e in f.enemies) {
        if (!e.isAlive) continue;
        final c = Offset(W * e.x, H * e.y);
        if (_onScreen(c)) out.add((e, c));
      }
    }
    for (final p in _bossProjectiles) {
      if (p.type == 'laser') continue;
      final c = Offset(W * p.x, H * p.y);
      if (_onScreen(c)) out.add((p, c));
    }
    final ace = _ace;
    if (ace != null && _onScreen(ace.pos)) out.add((ace, ace.pos));
    return out;
  }

  /// Current centre of a threat, or null when it is gone.
  Offset? _threatPos(Object t) {
    final W = _screenSize.width;
    final H = _screenSize.height;
    if (t is FallingObject) {
      if (!_fallingObjects.contains(t) || !_isDangerObj(t)) return null;
      final c = _objCenterPx(t);
      return _onScreen(c) ? c : null;
    }
    if (t is FormationEnemy) {
      return t.isAlive ? Offset(W * t.x, H * t.y) : null;
    }
    if (t is BossProjectile) {
      return _bossProjectiles.contains(t) ? Offset(W * t.x, H * t.y) : null;
    }
    if (t is _AceShip) return identical(t, _ace) ? t.pos : null;
    return null;
  }

  /// Hits one threat hard (destroys rocks and missiles, kills or badly
  /// damages enemy ships).
  void _smashThreat(Object t, int dmg, Random random) {
    if (t is FallingObject) {
      _destroyRock(t, random);
    } else if (t is FormationEnemy) {
      _damageEnemy(t, dmg);
    } else if (t is _AceShip) {
      _damageAce(dmg.toDouble(), t.pos);
    } else if (t is BossProjectile) {
      final c = _threatPos(t);
      if (c != null) _vfx.explosion(c, scale: 0.6);
      _bossProjectiles.remove(t);
    }
  }

  // ── Chain laser ────────────────────────────────────────────────────────

  /// Fires the chain laser from the nose if its cooldown is over.
  void _tryFireChainLaser(double cx, double cy, int damage, bool isCrit) {
    final lvl = _stormLevel;
    if (lvl < 1) return;
    final now = _fireClock.elapsedMilliseconds;
    final cd = lvl >= 3 ? 850 : 1100;
    if (now - _lastChainMs < cd) return;
    _lastChainMs = now;
    final b = Bullet(
      xPosition: cx / _screenSize.width,
      yPosition: (cy - _shipWidth * 0.5) / _screenSize.height,
      speed: 0.03,
      type: 'chain',
      damage: damage * 3,
      isCrit: isCrit,
    );
    _bullets.add(b);
    _vfx.muzzleBlast(
      Offset(cx, cy - _shipWidth * 0.5),
      const Color(0xFF4DF3FF),
    );
  }

  /// Lightning jumps from [from] to the nearest other threats and destroys
  /// them. [exclude] is the target the bolt itself hit.
  void _chainZap(Offset from, int dmg, Object? exclude) {
    final lvl = _stormLevel;
    final jumps = lvl >= 5
        ? 4
        : lvl >= 3
        ? 3
        : 2;
    final range = 190.0;
    final list =
        _threats()
            .where((t) => t.$1 != exclude && (t.$2 - from).distance < range)
            .toList()
          ..sort(
            (a, b) =>
                (a.$2 - from).distance.compareTo((b.$2 - from).distance),
          );
    final random = Random();
    var prev = from;
    for (final t in list.take(jumps)) {
      _arcs.add(_LightningArc(prev, t.$2, _vfx.time, random.nextInt(1 << 30)));
      _vfx.hit(t.$2, const Color(0xFF4DF3FF));
      _smashThreat(t.$1, dmg, random);
      prev = t.$2;
    }
    _vfx.hit(from, const Color(0xFF4DF3FF));
  }

  void _drawLightning(Canvas canvas) {
    final t = _vfx.time;
    _arcs.removeWhere((a) => t - a.t0 > 0.32);
    for (final arc in _arcs) {
      final life = 1 - (t - arc.t0) / 0.32;
      final rnd = Random(arc.seed + ((t * 30).floor()));
      final path = Path()..moveTo(arc.a.dx, arc.a.dy);
      final d = arc.b - arc.a;
      final len = d.distance;
      if (len < 1) continue;
      final n = Offset(-d.dy / len, d.dx / len);
      const segs = 9;
      for (int i = 1; i < segs; i++) {
        final p = arc.a + d * (i / segs) + n * ((rnd.nextDouble() - 0.5) * 22);
        path.lineTo(p.dx, p.dy);
      }
      path.lineTo(arc.b.dx, arc.b.dy);
      _arcGlowPaint
        ..color = const Color(0xFF4DF3FF).withValues(alpha: 0.8 * life)
        ..strokeWidth = 7;
      canvas.drawPath(path, _arcGlowPaint);
      _arcPaint
        ..color = Colors.white.withValues(alpha: life)
        ..strokeWidth = 1.8;
      canvas.drawPath(path, _arcPaint);
    }
  }

  // ── Ring bombs ─────────────────────────────────────────────────────────

  void _updateRingBombs(Random random) {
    final lvl = _stormLevel;
    final canFire =
        lvl >= 2 &&
        !_preRun &&
        !_isEnding &&
        !_podDead &&
        !_introActive &&
        _bossPhase != BossPhase.entering &&
        _bossPhase != BossPhase.dialogue &&
        _bossPhase != BossPhase.fightEntry;
    if (canFire) {
      _bombTimer += 0.016;
      final interval = lvl >= 4
          ? 1.5
          : lvl >= 3
          ? 1.8
          : 2.2;
      if (_bombTimer >= interval) {
        _bombTimer = 0;
        final count = lvl + 1; // L2: 3, L3: 4, L4: 5, L5: 6
        final c = _podCenter();
        const colors = [
          Color(0xFFFF8A1E),
          Color(0xFFFF3DD8),
          Color(0xFF39D8FF),
          Color(0xFFFFE14D),
        ];
        for (int i = 0; i < count; i++) {
          // Spread over the upper half-circle, with some jitter.
          final f = count == 1 ? 0.5 : i / (count - 1);
          final a = -pi / 2 + (f - 0.5) * 2.4 + (random.nextDouble() - 0.5) * 0.3;
          final speed = 3.5 + random.nextDouble() * 4.0;
          final size = 8.0 + random.nextDouble() * 9.0;
          final power = lvl >= 4 ? 1.25 : 1.0;
          _ringBombs.add(
            _RingBomb(
              c,
              Offset(cos(a), sin(a)) * speed,
              size,
              size * (6.5 + random.nextDouble() * 3.0) * power,
              0.6 + random.nextDouble() * 0.7,
              colors[random.nextInt(colors.length)],
            ),
          );
        }
        _vfx.muzzleBlast(c, const Color(0xFFFFB13B));
      }
    }

    if (_ringBombs.isEmpty) return;
    final threats = _threats();
    final done = <_RingBomb>[];
    for (final b in _ringBombs) {
      b.age += 0.016;
      b.pos += b.vel;
      b.vel *= 0.985;
      bool boom = b.age >= b.fuse || !_onScreen(b.pos);
      if (!boom) {
        for (final t in threats) {
          if ((t.$2 - b.pos).distance < b.size + 22) {
            boom = true;
            break;
          }
        }
      }
      if (boom) done.add(b);
    }
    for (final b in done) {
      _ringBombs.remove(b);
      _explodeRingBomb(b, random);
    }
  }

  void _explodeRingBomb(_RingBomb b, Random random) {
    _vfx.explosion(b.pos, scale: b.blast / 70, tint: b.color);
    _shakeScreen(2.0 + b.blast / 40);
    final dmg = (_calcBulletDamage().damage * (1 + b.size / 8)).round();
    for (final t in _threats()) {
      final d = (t.$2 - b.pos).distance;
      if (d > b.blast) continue;
      final o = t.$1;
      if (o is FallingObject) {
        o.hitPoints -= b.size > 10 ? 3 : 2;
        if (o.hitPoints <= 0) _destroyRock(o, random);
      } else {
        _smashThreat(o, dmg, random);
      }
    }
    // Boss takes blast damage too.
    if (_bossPhase == BossPhase.fighting) {
      final bc = Offset(
        _bossX * _screenSize.width,
        _bossY * _screenSize.height + _GameScreenState._bossHeight / 2,
      );
      if ((bc - b.pos).distance < b.blast + _GameScreenState._bossWidth / 2) {
        _bossHP = max(0, _bossHP - dmg);
        _showFloatingText(b.pos.dx, b.pos.dy, '-$dmg');
        _triggerBossHitFlash();
      }
    }
  }

  void _drawRingBombs(Canvas canvas) {
    final t = _vfx.time;
    for (final b in _ringBombs) {
      final left = (b.fuse - b.age).clamp(0.0, 1.0);
      final pulse = 1 + 0.18 * sin(t * (left < 0.3 ? 40 : 16) + b.size);
      final r = b.size * pulse;
      _bombGlowPaint
        ..color = b.color.withValues(alpha: 0.8)
        ..strokeWidth = 5;
      canvas.drawCircle(b.pos, r, _bombGlowPaint);
      _bombPaint
        ..color = Color.lerp(b.color, Colors.white, 0.5)!
        ..strokeWidth = 2.2;
      canvas.drawCircle(b.pos, r, _bombPaint);
      // Rotating outer dashes.
      _bombPaint
        ..color = b.color.withValues(alpha: 0.8)
        ..strokeWidth = 1.4;
      final rr = Rect.fromCircle(center: b.pos, radius: r + 4);
      for (int k = 0; k < 3; k++) {
        canvas.drawArc(rr, t * 6 + k * 2.094, 0.9, false, _bombPaint);
      }
      _bombCorePaint.color = Colors.white.withValues(alpha: 0.9);
      canvas.drawCircle(b.pos, r * 0.3, _bombCorePaint);
    }
  }

  // ── Guard drones ───────────────────────────────────────────────────────

  void _updateDrones(Random random) {
    final count = _cards.droneCount;
    if (count <= 0 || _preRun || _isEnding || _podDead) {
      _drones.clear();
      return;
    }
    final c = _podCenter();
    final lvl = _cards.levelOf(CardId.drone);

    // Launch a new drone when one is missing.
    if (_drones.length < count) {
      _droneRespawn -= 0.016;
      if (_droneRespawn <= 0) {
        _drones.add(_GuardDrone(c, random.nextDouble() * pi * 2));
        _vfx.hit(c, const Color(0xFF39D8FF));
        _droneRespawn = lvl >= 3
            ? 2.0
            : lvl >= 2
            ? 3.0
            : 4.0;
      }
    }

    final threats = _threats();
    final orbitR = _shieldRadius + 16;
    final done = <_GuardDrone>[];
    for (int i = 0; i < _drones.length; i++) {
      final d = _drones[i];
      if (!d.attacking) {
        d.orbitTime += 0.016;
        final a = _vfx.time * 2.6 + d.phase + i * 2 * pi / max(1, count);
        final goal = c + Offset(cos(a), sin(a) * 0.85) * orbitR;
        d.vel = (goal - d.pos) * 0.3;
        d.pos += d.vel;
        // Pick a target: something close is attacked at once; after 5 s
        // the drone dives into the nearest threat anywhere on screen.
        final reach = d.orbitTime >= 5.0 ? 2000.0 : 150.0;
        (Object, Offset)? best;
        double bestD = reach;
        for (final t in threats) {
          if (_drones.any((o) => o != d && o.target == t.$1)) continue;
          final dist = (t.$2 - c).distance;
          if (dist < bestD) {
            bestD = dist;
            best = t;
          }
        }
        if (best != null) {
          d.attacking = true;
          d.target = best.$1;
        }
      } else {
        final tp = d.target == null ? null : _threatPos(d.target!);
        if (tp == null) {
          d.attacking = false;
          d.target = null;
          continue;
        }
        final to = tp - d.pos;
        final dist = to.distance;
        if (dist < 20) {
          done.add(d);
          continue;
        }
        final dir = to / dist;
        d.vel = Offset.lerp(d.vel, dir * 12, 0.25)!;
        d.pos += d.vel;
        _vfx.thruster(d.pos - dir * 8, const Color(0xFFFF6A3D), strength: 0.6);
      }
    }
    for (final d in done) {
      _drones.remove(d);
      final dmg = _calcBulletDamage().damage * 4 + 200;
      if (d.target != null) _smashThreat(d.target!, dmg, random);
      _vfx.explosion(d.pos, scale: 1.1, tint: const Color(0xFFFFB13B));
      _shakeScreen(4.0);
      // Splash damage around the impact.
      for (final t in _threats()) {
        if ((t.$2 - d.pos).distance < 55) _smashThreat(t.$1, dmg, random);
      }
      _droneRespawn = lvl >= 3
          ? 2.0
          : lvl >= 2
          ? 3.0
          : 4.0;
    }

    // Orbiting drones block enemy lasers that touch them.
    final f = _enemyFormation;
    if (f != null && f.enemyBullets.isNotEmpty) {
      final W = _screenSize.width;
      final H = _screenSize.height;
      f.enemyBullets.removeWhere((eb) {
        final p = Offset(W * eb.x, H * eb.y);
        for (final d in _drones) {
          if (!d.attacking && (p - d.pos).distance < 16) {
            _vfx.hit(p, const Color(0xFF3DFF6E));
            return true;
          }
        }
        return false;
      });
    }
  }

  Widget _buildDroneLayer() {
    return Stack(
      children: [
        for (final d in _drones)
          Positioned(
            left: d.pos.dx - 15,
            top: d.pos.dy - 15,
            child: Transform.rotate(
              angle: d.attacking
                  ? atan2(d.vel.dx, -d.vel.dy)
                  : 0.0,
              child: Image.asset(
                'assets/images/level-assets/military-drone.png',
                width: 30,
                height: 30,
              ),
            ),
          ),
      ],
    );
  }
}
