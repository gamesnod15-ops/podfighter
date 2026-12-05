part of 'game_screen.dart';

// ─── Hull health, heal pickups and the button controls ─────────────────────
//
// The ship no longer dies from a single hit: hits without a shield take hull
// health (bar in the header). Destroyed enemies, rocks and ace ships sometimes
// drop a glowing green plus (assets/images/pickups/health_plus.png); flying
// into it restores hull health. Controls: left/right buttons bottom-left,
// a hold-to-fire button bottom-right.

/// A falling green heal pickup, in screen pixels.
class _HealPickup {
  Offset pos;
  double vx;
  double age = 0;
  _HealPickup(this.pos, this.vx);
}

const String _healAsset = 'assets/images/pickups/health_plus.png';

extension _GameScreenHullExt on _GameScreenState {
  // ── Ship size and place ────────────────────────────────────────────────

  /// Ship sprite scale, from the screen width: about 13% of the width,
  /// so the ship looks the same on small and large phones.
  double get _shipScale {
    final w = _screenSize.width;
    if (w <= 0) return 0.7;
    return (w * 0.13 / PodWidgetWarship.width).clamp(0.55, 0.85);
  }

  /// Distance (px) from the screen bottom up to the ship's centre.
  double get _podCenterUp => _GameScreenState._podBottom + 64;

  // ── Hull damage ────────────────────────────────────────────────────────

  /// Seconds of invulnerability after a hull hit.
  static const double _hullGrace = 0.8;

  /// The ship blinks while it is invulnerable after a hit.
  double get _hullBlinkOpacity {
    final age = _vfx.time - _hullHitTime;
    if (age < 0 || age >= _hullGrace) return 1.0;
    return (age * 16).floor().isEven ? 0.35 : 1.0;
  }

  /// Takes [damage] from the hull. Returns true while the ship survives,
  /// false when the hull is empty (the caller destroys the ship).
  bool _hullHit(double damage, Offset at) {
    final t = _vfx.time;
    if (t - _hullHitTime < _hullGrace) return true; // still blinking
    _hull = max(0.0, _hull - damage);
    _hullHitTime = t;
    if (_hull <= 0) return false;
    _vfx.hit(at, const Color(0xFFFF5A3A));
    _vfx.hit(_podCenter(), const Color(0xFFFFB13B));
    _triggerPodHitFlash();
    _shakeScreen(5.0);
    HapticService.strongVibration();
    _setState_(() {});
    return true;
  }

  // ── Heal pickups ───────────────────────────────────────────────────────

  /// Drops a heal pickup at [at] (screen px) with the given [chance].
  void _maybeDropHeal(Offset at, double chance) {
    if (_isEnding || _podDead || _preRun || _heals.length >= 3) return;
    final rnd = Random();
    if (rnd.nextDouble() >= chance) return;
    _heals.add(_HealPickup(at, (rnd.nextDouble() - 0.5) * 0.8));
  }

  /// Moves heal pickups down, pulls them to a nearby ship and collects them.
  void _updateHeals(Random random) {
    if (_heals.isEmpty) return;
    final c = _podCenter();
    final h = _screenSize.height;
    for (int i = _heals.length - 1; i >= 0; i--) {
      final p = _heals[i];
      p.age += 0.016;
      var pos = p.pos.translate(p.vx + 0.5 * sin(p.age * 3), 1.6);
      // Small magnet once the ship is close.
      final to = c - pos;
      final d = to.distance;
      if (d < 90 && !_podDead) pos += to / d * 3.0;
      p.pos = pos;
      if (!_podDead && d < _shipWidth * 0.5 + 18) {
        _heals.removeAt(i);
        _hull = min(_GameScreenState._hullMax, _hull + 25);
        _pickupFx(pos, 'heal', '');
        AudioService().playSound('collect');
        HapticService.lightVibration();
        continue;
      }
      if (pos.dy > h + 30) _heals.removeAt(i);
    }
  }

  List<Widget> _buildHealPickups() {
    const size = 34.0;
    return [
      for (final p in _heals)
        Positioned(
          left: p.pos.dx - size / 2,
          top: p.pos.dy - size / 2,
          child: IgnorePointer(
            child: Transform.scale(
              scale: 1 + 0.1 * sin(p.age * 7),
              child: Image.asset(_healAsset, width: size, height: size),
            ),
          ),
        ),
    ];
  }

  // ── Fire button ────────────────────────────────────────────────────────

  /// Hold-to-fire button (bottom-right).
  Widget _buildFireButton(double size) {
    final pressed = _firing;
    void set(bool v) {
      if (_firing == v) return;
      _setState_(() => _firing = v);
      if (v) _tryFire();
    }

    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (_) => set(true),
      onPointerUp: (_) => set(false),
      onPointerCancel: (_) => set(false),
      child: AnimatedScale(
        duration: const Duration(milliseconds: 90),
        scale: pressed ? 0.9 : 1.0,
        child: HudFireButtonArt(size: size, pressed: pressed),
      ),
    );
  }
}
