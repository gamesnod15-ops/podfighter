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
const Color _healGreen = Color(0xFF3DFF6E);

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

  // ── HUD ────────────────────────────────────────────────────────────────

  /// Hull health bar under the fuel bar: green plus icon + bar.
  Widget _buildHullBar() {
    final frac = (_hull / _GameScreenState._hullMax).clamp(0.0, 1.0);
    final color = frac > 0.5
        ? _healGreen
        : frac > 0.25
        ? const Color(0xFFFFC43B)
        : const Color(0xFFFF3B3B);
    final hitAge = _vfx.time - _hullHitTime;
    final flash = hitAge >= 0 && hitAge < 0.3;
    return Row(
      children: [
        Image.asset(_healAsset, width: 20, height: 20),
        const SizedBox(width: 4),
        Expanded(
          child: Container(
            height: 10,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(5),
              border: Border.all(
                color: flash ? Colors.white : color.withValues(alpha: 0.8),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.25),
                  blurRadius: 6,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: frac,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color.lerp(color, Colors.white, 0.45)!,
                        color,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ── Fire button ────────────────────────────────────────────────────────

  /// Hold-to-fire button (bottom-right).
  Widget _buildFireButton() {
    const red = Color(0xFFFF3B3B);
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
        child: Container(
          width: 76,
          height: 76,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                red.withValues(alpha: pressed ? 0.75 : 0.5),
                const Color(0xFF7A0A14).withValues(alpha: 0.55),
              ],
            ),
            border: Border.all(
              color: Color.lerp(red, Colors.white, pressed ? 0.6 : 0.3)!,
              width: 2.5,
            ),
            boxShadow: [
              BoxShadow(
                color: red.withValues(alpha: pressed ? 0.8 : 0.5),
                blurRadius: pressed ? 22 : 14,
              ),
            ],
          ),
          child: const CustomPaint(painter: _ReticlePainter()),
        ),
      ),
    );
  }
}

/// Crosshair drawn on the fire button.
class _ReticlePainter extends CustomPainter {
  const _ReticlePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide * 0.24;
    final p = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(c, r, p);
    for (int i = 0; i < 4; i++) {
      final a = i * pi / 2;
      final d = Offset(cos(a), sin(a));
      canvas.drawLine(c + d * (r - 5), c + d * (r + 8), p);
    }
    canvas.drawCircle(c, 3, p..style = PaintingStyle.fill);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
