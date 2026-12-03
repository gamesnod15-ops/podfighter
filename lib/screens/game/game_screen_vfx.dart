part of 'game_screen.dart';

/// Visual-effects glue for the game screen: drives the [VfxSystem] ticker and
/// describes the state-driven glow (plasma bolts, engine flames, halos).
extension _GameScreenVfxExt on _GameScreenState {
  void _initVfx() {
    VfxTextures.ensureLoaded();
    _vfx.underBuilder = _buildVfxUnder;
    _vfx.overBuilder = _buildVfxOver;
    _vfxTicker = createTicker((elapsed) {
      final dt = (elapsed - _vfxLastTick).inMicroseconds / 1e6;
      // FPS limit: skip frames until a full frame interval has passed.
      final minDt = 1 / GameSettings.instance.fpsLimit - 0.002;
      if (dt < minDt) return;
      _vfxLastTick = elapsed;
      _updateEnginePower(dt.clamp(0.0, 0.05));
      _vfx.tick(dt);
    })..start();
  }

  bool get _usesWarship => _activeSkinAsset == null;

  /// Smooths the engine flame strength: fades out when the engine is cut
  /// (fuel empty / end of run) and sputters when fuel is nearly gone.
  void _updateEnginePower(double dt) {
    final t = _vfx.time;
    double target;
    if (_engineOff || _podDead) {
      target = 0;
    } else if (_fuelPercent < 0.12 && !_preRun) {
      // Low fuel: the flame coughs and drops out irregularly.
      final n = sin(t * 23.0) + sin(t * 37.3 + 1.3) + sin(t * 8.1);
      target = n > 1.2 ? 0.15 : 0.55 + 0.45 * (_fuelPercent / 0.12);
    } else {
      target = 1;
    }
    final prev = _enginePower;
    final rate = target < prev ? 7.0 : 14.0;
    _enginePower += (target - prev) * min(1.0, dt * rate);
    // Engine just died: a puff of smoke from each nozzle.
    if (prev >= 0.35 && _enginePower < 0.35 && target == 0 && !_podDead &&
        !_screenSize.isEmpty) {
      if (_usesWarship) {
        for (final n in _warshipNozzles()) {
          for (int i = 0; i < 3; i++) {
            _vfx.engineSmoke(n.pos, scale: n.main ? 1.0 : 0.75);
          }
        }
      } else {
        for (int i = 0; i < 3; i++) {
          _vfx.engineSmoke(_podNozzle());
        }
      }
    }
  }

  /// Centre of the player's ship in screen pixels.
  Offset _podCenter() =>
      Offset(_screenSize.width * _podPositionX + 12, _screenSize.height - 114);

  /// Destroys the player's ship: hides the sprite and plays one clean
  /// explosion sequence (main blast, then two smaller follow-ups).
  void _destroyShip() {
    if (_podDead) return;
    final c = _podCenter();
    _setState_(() => _podDead = true);
    _enginePower = 0;
    _vfx.explosion(c, scale: 2.0);
    _vfx.explosion(c, scale: 0.9, tint: const Color(0xFF8FD8FF));
    _shakeScreen(12.0);
    HapticService.strongVibration();
    Future.delayed(const Duration(milliseconds: 150), () {
      if (!mounted) return;
      _vfx.explosion(c.translate(-20, 10), scale: 0.9);
    });
    Future.delayed(const Duration(milliseconds: 320), () {
      if (!mounted) return;
      _vfx.explosion(c.translate(18, -8), scale: 0.75);
    });
  }

  /// Screen position of the pod's main engine nozzle.
  Offset _podNozzle() {
    if (_usesWarship) return _warshipNozzles()[1].pos;
    final s = _screenSize;
    return Offset(s.width * _podPositionX + 12, s.height - 82);
  }

  /// The warship's three nozzle exits in screen pixels (left, main, right),
  /// derived from the sprite layout (assets/images/ship/warship.png,
  /// 300x279, drawn 76px wide centred in the 64x128 pod box).
  List<({Offset pos, double width, bool main})> _warshipNozzles() {
    final s = _screenSize;
    const w = PodWidgetWarship.width;
    const h = w * 279 / 300;
    final cx = s.width * _podPositionX + 12;
    final top = s.height - 114 - h / 2;
    final roll = _podRoll;
    Offset at(double fx, double fy) {
      // rotate around the sprite centre by the pod roll
      final dx = (fx - 0.5) * w;
      final dy = (fy - 0.5) * h;
      return Offset(cx + dx * cos(roll) - dy * sin(roll),
          top + h / 2 + dx * sin(roll) + dy * cos(roll));
    }
    return [
      (pos: at(0.328, 0.915), width: w * 0.095, main: false),
      (pos: at(0.501, 0.968), width: w * 0.136, main: true),
      (pos: at(0.673, 0.915), width: w * 0.095, main: false),
    ];
  }

  static const Color _cBlue = Color(0xFF2E8BFF);
  static const Color _cGreen = Color(0xFF2EFF7A);
  static const Color _cRed = Color(0xFFFF2E3E);
  static const Color _cPurple = Color(0xFFB04DFF);
  static const Color _cOrange = Color(0xFFFF8A1E);

  Color _bulletColor(String type) {
    switch (type) {
      case 'green':
        return _cGreen;
      case 'red':
        return _cRed;
      case 'purple':
        return _cPurple;
      case 'orange':
        return _cOrange;
      default:
        return _cBlue;
    }
  }

  double _bulletLength(String type) {
    switch (type) {
      case 'green':
        return 30;
      case 'red':
        return 50;
      case 'purple':
        return 32;
      case 'orange':
        return 38;
      default:
        return 44;
    }
  }

  /// Visual width (px) of a falling object sprite (matches the build code).
  double _objVisualWidth(String path) {
    if (path.contains('station')) return 90;
    if (path == 'fuel_tank') return 45;
    if (path.endsWith('rock.png')) return 50;
    return 44;
  }

  /// Centre of a falling object in screen pixels (objects are positioned
  /// by their top-left corner).
  Offset _objCenterPx(FallingObject o) {
    final w = _objVisualWidth(o.assetPath);
    final h = w * _objAspect(o.assetPath);
    return Offset(
      _screenSize.width * o.xPosition + w / 2,
      _screenSize.height * o.yPosition + h / 2,
    );
  }

  /// Height / width of each falling-object sprite (sprites are laid out by
  /// width, so their height follows the image aspect ratio).
  double _objAspect(String path) {
    if (path == 'fuel_tank') return 1016 / 788;
    final name = path.split('/').last;
    switch (name) {
      case 'accent-blue-diamond.png':
        return 284 / 207;
      case 'accent-red-diamond.png':
        return 243 / 244;
      case 'blue-diamond.png':
        return 302 / 248;
      case 'orange-diamond.png':
        return 311 / 241;
      case 'red-diamond.png':
        return 406 / 266;
      case 'box.png':
        return 1277 / 1024;
      case 'station.png':
      case 'spacestationdamaged.png':
        return 1024 / 1536;
      case 'gray-rock.png':
        return 270 / 276;
      default:
        return 1.0;
    }
  }

  /// Explosion centred on a falling object (asteroid, station...).
  void _explodeObject(FallingObject o, {double scale = 1.0}) {
    final w = _objVisualWidth(o.assetPath);
    _vfx.explosion(_objCenterPx(o), scale: scale * (w >= 90 ? 1.5 : 1.0));
  }

  Color? _haloColor(String path) {
    if (path == 'fuel_tank') return const Color(0xFF39FF88);
    if (path.endsWith('box.png')) return const Color(0xFFFFC23A);
    if (path.contains('diamond')) {
      if (path.contains('red')) return const Color(0xFFFF3B5C);
      if (path.contains('orange')) return const Color(0xFFFF9A2E);
      return const Color(0xFF3DA5FF);
    }
    if (path.endsWith('hamburger.png') || path.endsWith('cake.png')) {
      return const Color(0xFFFFB45A);
    }
    return null;
  }

  Color _enemyEngineColor(FormationEnemy e) {
    final n = e.type.name.toLowerCase();
    if (n.contains('blue')) return const Color(0xFF3FB6FF);
    if (n.contains('purp')) return const Color(0xFFD046FF);
    if (n.contains('grek')) return const Color(0xFF5CFF6A);
    return const Color(0xFFFF5A1F);
  }

  /// Glow drawn BELOW the game sprites.
  void _buildVfxUnder(VfxBatch b) {
    final size = _screenSize;
    if (size.isEmpty) return;
    final t = _vfx.time;

    // Collectible halos (diamonds, fuel, crates) — pulse gently.
    for (int i = 0; i < _fallingObjects.length; i++) {
      final o = _fallingObjects[i];
      if (o.yPosition < -0.15 || o.yPosition > 1.05) continue;
      final c = _haloColor(o.assetPath);
      if (c == null) continue;
      final w = _objVisualWidth(o.assetPath);
      final center = _objCenterPx(o);
      final pulse = 0.85 + 0.15 * sin(t * 4.2 + i * 1.7);
      b.glow(center.dx, center.dy, w * 2.1 * pulse, c.withValues(alpha: 0.75));
      b.glow(center.dx, center.dy, w * 1.1, c.withValues(alpha: 0.55));
    }

    // Enemy engines + ambient red glow.
    final f = _enemyFormation;
    if (f != null && f.isActive) {
      for (int i = 0; i < f.enemies.length; i++) {
        final e = f.enemies[i];
        if (!e.isAlive) continue;
        final cx = size.width * e.x;
        final cy = size.height * e.y;
        final sz = e.size;
        final ec = _enemyEngineColor(e);
        final flick = 0.82 + 0.18 * sin(t * 31 + i * 2.3);
        b.glow(cx, cy, sz * 1.3, ec.withValues(alpha: 0.16));
        for (final side in const [-1.0, 1.0]) {
          final ex = cx + side * sz * 0.2;
          final ey = cy + sz * 0.36;
          b.glow(ex, ey, sz * 0.42 * flick, ec);
          b.flame(ex, ey, sz * 0.5 * flick, ec);
        }
      }
    }

    // Pod engine flame.
    final p = _enginePower;
    if (!_podDead && p > 0.02) {
      final flick = 0.88 + 0.12 * sin(t * 37) + 0.05 * sin(t * 71);
      final idle = (_preRun ? 0.6 : 1.0) * p;
      if (_usesWarship) {
        for (final n in _warshipNozzles()) {
          final x = n.pos.dx;
          final y = n.pos.dy;
          final len = (n.main ? 64.0 : 46.0) * flick * idle;
          b.glow(x, y + len * 0.3, n.width * 2.6 * idle,
              const Color(0xCC1E8CFF));
          b.flame(x, y - 3, len * 1.15, const Color(0xFF1560FF));
          b.flame(x, y - 3, len, const Color(0xFF2A8CFF));
          b.flame(x, y - 3, len, const Color(0xFF2A8CFF));
          b.flame(x, y - 3, len * 0.75, const Color(0xFF9ADFFF));
          b.flame(x, y - 3, len * 0.75, const Color(0xFF9ADFFF));
          b.flame(x, y - 3, len * 0.5, const Color(0xFFFFFFFF));
          b.flame(x, y - 3, len * 0.5, const Color(0xFFFFFFFF));
          b.glow(x, y, n.width * 0.9 * idle, const Color(0xFFE8FBFF));
        }
      } else {
        final n = _podNozzle();
        b.glow(n.dx, n.dy + 8, 60 * idle, const Color(0xCC2F86FF));
        b.flame(n.dx, n.dy - 4, 100 * flick * idle, const Color(0xFF2F7DFF));
        b.flame(n.dx, n.dy - 4, 100 * flick * idle, const Color(0xFF1F5FFF));
        b.flame(n.dx, n.dy - 4, 66 * flick * idle, const Color(0xFF8FD0FF));
        b.flame(n.dx, n.dy - 4, 66 * flick * idle, const Color(0xFF8FD0FF));
        b.flame(n.dx, n.dy - 4, 36 * flick * idle, const Color(0xFFFFFFFF));
        b.glow(n.dx, n.dy + 2, 16 * idle, const Color(0xFFE8F6FF));
      }
    }
  }

  /// Glow drawn ABOVE the game sprites (together with particles).
  void _buildVfxOver(VfxBatch b) {
    final size = _screenSize;
    if (size.isEmpty) return;
    final t = _vfx.time;

    // Player plasma bolts.
    for (final bullet in _bullets) {
      final c = _bulletColor(bullet.type);
      final len = _bulletLength(bullet.type) * (bullet.isCrit ? 1.25 : 1.0);
      final x = size.width * bullet.xPosition;
      final y = size.height * bullet.yPosition;
      b.bolt(x, y - 10, len * 2.3, c);
      b.bolt(x, y - 4, len * 1.4, c);
      b.core(x, y, len * 1.1, Color.lerp(c, Colors.white, 0.75)!);
      b.glow(x, y + 4, 26, c.withValues(alpha: 0.8));
      b.glow(x, y + 3, 12, Colors.white);
      if (bullet.isCrit) {
        b.glow(x, y + 6, 22, const Color(0xFFFFE066).withValues(alpha: 0.6));
      }
    }

    // Rocket engines.
    for (final r in _rockets) {
      final x = size.width * r.xPosition;
      final y = size.height * r.yPosition + 22;
      final flick = 0.85 + 0.15 * sin(t * 40);
      b.glow(x, y, 16 * flick, const Color(0xFFFFA040));
      b.flame(x, y, 26 * flick, const Color(0xFFFFC070));
    }

    // Enemy energy shots (glowing orbs).
    final f = _enemyFormation;
    if (f != null && f.isHighType) {
      final c = f.enemyType == EnemyType.highBlue
          ? const Color(0xFF44AAFF)
          : const Color(0xFF88FF44);
      for (final eb in f.enemyBullets) {
        final x = size.width * eb.x;
        final y = size.height * eb.y;
        b.glow(x, y, 16, c.withValues(alpha: 0.9));
        b.glow(x, y, 6, Colors.white);
        b.bolt(x, y - 22, 34, c.withValues(alpha: 0.5));
      }
    }
  }
}
