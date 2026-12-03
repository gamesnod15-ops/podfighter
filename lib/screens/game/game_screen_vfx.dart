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
      _vfxLastTick = elapsed;
      _vfx.tick(dt);
    })..start();
  }

  /// Screen position of the pod's main engine nozzle.
  Offset _podNozzle() {
    final s = _screenSize;
    return Offset(s.width * _podPositionX + 12, s.height - 82);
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
    if (!_podDead && !_engineOff) {
      final n = _podNozzle();
      final flick = 0.88 + 0.12 * sin(t * 37) + 0.05 * sin(t * 71);
      final idle = _preRun ? 0.6 : 1.0;
      b.glow(n.dx, n.dy + 8, 60 * idle, const Color(0xCC2F86FF));
      b.flame(n.dx, n.dy - 4, 100 * flick * idle, const Color(0xFF2F7DFF));
      b.flame(n.dx, n.dy - 4, 100 * flick * idle, const Color(0xFF1F5FFF));
      b.flame(n.dx, n.dy - 4, 66 * flick * idle, const Color(0xFF8FD0FF));
      b.flame(n.dx, n.dy - 4, 66 * flick * idle, const Color(0xFF8FD0FF));
      b.flame(n.dx, n.dy - 4, 36 * flick * idle, const Color(0xFFFFFFFF));
      b.glow(n.dx, n.dy + 2, 16 * idle, const Color(0xFFE8F6FF));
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
