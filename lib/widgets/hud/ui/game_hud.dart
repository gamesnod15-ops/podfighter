import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// In-game HUD pieces drawn from assets/images/game-hud/.
///
/// The art comes from a 941-wide reference screen where every asset is 1:1,
/// so all positions below are in those design pixels and are multiplied by
/// [hudScale].
const String _hud = 'assets/images/game-hud';

/// Scale from the 941-wide design grid to the screen.
double hudScale(double screenW) => (screenW / 941).clamp(0.36, 0.8);

const Color _textWhite = Color(0xFFF2FAFF);
const Color _healthText = Color(0xFF8DFF78);
const Color _fuelText = Color(0xFF7FE8FF);
const Color _warnYellow = Color(0xFFFFC43B);
const Color _warnRed = Color(0xFFFF3B3B);

List<Shadow> _glow(Color c) => [
  Shadow(color: c.withValues(alpha: 0.55), blurRadius: 6),
  const Shadow(color: Colors.black54, blurRadius: 2),
];

// ── Top HUD: coin + km panels, settings, health + fuel bars ─────────────────

class GameTopHud extends StatelessWidget {
  final double scale;
  final int coins;
  final int reach;
  final GlobalKey? coinKey;
  final VoidCallback? onSettings;
  final bool showBars;
  final double healthFrac;
  final bool healthFlash;
  final double fuelFrac;

  const GameTopHud({
    super.key,
    required this.scale,
    required this.coins,
    required this.reach,
    required this.healthFrac,
    required this.fuelFrac,
    this.coinKey,
    this.onSettings,
    this.showBars = true,
    this.healthFlash = false,
  });

  @override
  Widget build(BuildContext context) {
    final s = scale;
    return SizedBox(
      width: 941 * s,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 59 * s,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: 37 * s,
                  top: 3 * s,
                  child: _CoinPanel(scale: s, coins: coins, coinKey: coinKey),
                ),
                Positioned(
                  left: 235 * s,
                  top: 3 * s,
                  child: _KmPanel(scale: s, reach: reach),
                ),
                Positioned(
                  right: 36 * s,
                  top: 0,
                  child: _SettingsButton(scale: s, onTap: onSettings),
                ),
              ],
            ),
          ),
          if (showBars) ...[
            SizedBox(height: 16 * s),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                HudBar(
                  scale: s,
                  frame: '$_hud/bar_health_frame.png',
                  fill: '$_hud/bar_health_fill.png',
                  fillRect: const Rect.fromLTWH(59, 13, 244, 25),
                  icon: '$_hud/ic_health.png',
                  iconRect: const Rect.fromLTWH(18, 9, 31, 32),
                  frac: healthFrac,
                  textColor: healthFrac <= 0.25
                      ? _warnRed
                      : healthFrac <= 0.5
                      ? _warnYellow
                      : _healthText,
                  fillTint: healthFrac <= 0.25
                      ? _warnRed
                      : healthFrac <= 0.5
                      ? _warnYellow
                      : null,
                  flash: healthFlash,
                ),
                SizedBox(width: 25 * s),
                Image.asset('$_hud/divider.png', width: 12 * s, height: 35 * s),
                SizedBox(width: 25 * s),
                HudBar(
                  scale: s,
                  frame: '$_hud/bar_fuel_frame.png',
                  fill: '$_hud/bar_fuel_fill.png',
                  fillRect: const Rect.fromLTWH(57, 13, 248, 25),
                  icon: '$_hud/ic_fuel.png',
                  iconRect: const Rect.fromLTWH(21, 9, 32, 32),
                  frac: fuelFrac,
                  textColor: fuelFrac <= 0.2 ? Colors.orangeAccent : _fuelText,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _CoinPanel extends StatelessWidget {
  final double scale;
  final int coins;
  final GlobalKey? coinKey;
  const _CoinPanel({required this.scale, required this.coins, this.coinKey});

  @override
  Widget build(BuildContext context) {
    final s = scale;
    return SizedBox(
      width: 181 * s,
      height: 52 * s,
      child: Stack(
        children: [
          Positioned.fill(child: Image.asset('$_hud/coin_panel.png')),
          Positioned(
            left: 23 * s,
            top: 6 * s,
            width: 39 * s,
            height: 38 * s,
            child: Image.asset('$_hud/ic_coin.png', key: coinKey),
          ),
          Positioned(
            left: 70 * s,
            top: 6 * s,
            width: 60 * s,
            height: 38 * s,
            child: _FitText('$coins', size: 27 * s),
          ),
          Positioned(
            left: 135 * s,
            top: 11 * s,
            width: 27 * s,
            height: 28 * s,
            child: Image.asset('$_hud/ic_plus.png'),
          ),
        ],
      ),
    );
  }
}

class _KmPanel extends StatelessWidget {
  final double scale;
  final int reach;
  const _KmPanel({required this.scale, required this.reach});

  @override
  Widget build(BuildContext context) {
    final s = scale;
    return SizedBox(
      width: 180 * s,
      height: 52 * s,
      child: Stack(
        children: [
          Positioned.fill(child: Image.asset('$_hud/km_panel.png')),
          Positioned(
            left: 24 * s,
            top: 6 * s,
            width: 32 * s,
            height: 38 * s,
            child: Image.asset('$_hud/ic_km.png'),
          ),
          Positioned(
            left: 68 * s,
            top: 6 * s,
            width: 92 * s,
            height: 38 * s,
            child: _FitText('$reach km', size: 27 * s),
          ),
        ],
      ),
    );
  }
}

class _SettingsButton extends StatelessWidget {
  final double scale;
  final VoidCallback? onTap;
  const _SettingsButton({required this.scale, this.onTap});

  @override
  Widget build(BuildContext context) {
    final w = 63 * scale;
    final h = 59 * scale;
    // Pad the hit area to at least 44 px without moving the art.
    final padX = math.max(0.0, (44 - w) / 2);
    final padY = math.max(0.0, (44 - h) / 2);
    return Transform.translate(
      offset: Offset(padX, -padY),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: padX, vertical: padY),
          child: Image.asset('$_hud/settings_button.png', width: w, height: h),
        ),
      ),
    );
  }
}

class _FitText extends StatelessWidget {
  final String text;
  final double size;
  final Color color;
  const _FitText(this.text, {required this.size, this.color = _textWhite});

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text(
        text,
        maxLines: 1,
        style: TextStyle(
          color: color,
          fontSize: size,
          fontWeight: FontWeight.w600,
          height: 1.0,
          shadows: _glow(color),
        ),
      ),
    );
  }
}

/// A framed bar (382x50 design px) with a fill image clipped to [frac].
class HudBar extends StatelessWidget {
  final double scale;
  final String frame;
  final String fill;
  final Rect fillRect;
  final String icon;
  final Rect iconRect;
  final double frac;
  final Color textColor;
  final Color? fillTint;
  final bool flash;

  const HudBar({
    super.key,
    required this.scale,
    required this.frame,
    required this.fill,
    required this.fillRect,
    required this.icon,
    required this.iconRect,
    required this.frac,
    required this.textColor,
    this.fillTint,
    this.flash = false,
  });

  @override
  Widget build(BuildContext context) {
    final s = scale;
    final f = frac.clamp(0.0, 1.0);
    Positioned at(Rect r, Widget child) => Positioned(
      left: r.left * s,
      top: r.top * s,
      width: r.width * s,
      height: r.height * s,
      child: child,
    );
    return SizedBox(
      width: 382 * s,
      height: 50 * s,
      child: Stack(
        children: [
          Positioned.fill(child: Image.asset(frame, fit: BoxFit.fill)),
          if (flash)
            Positioned.fill(
              child: Image.asset(
                frame,
                fit: BoxFit.fill,
                color: Colors.white.withValues(alpha: 0.35),
                colorBlendMode: BlendMode.srcATop,
              ),
            ),
          at(
            fillRect,
            ClipRect(
              child: Align(
                alignment: Alignment.centerLeft,
                widthFactor: f,
                child: Image.asset(
                  fill,
                  width: fillRect.width * s,
                  height: fillRect.height * s,
                  fit: BoxFit.fill,
                  color: fillTint?.withValues(alpha: 0.6),
                  colorBlendMode: fillTint == null ? null : BlendMode.srcATop,
                ),
              ),
            ),
          ),
          at(iconRect, Image.asset(icon)),
          at(
            const Rect.fromLTWH(309, 12, 62, 26),
            _FitText('${(f * 100).round()}%', size: 21 * s, color: textColor),
          ),
        ],
      ),
    );
  }
}

// ── Rocket cooldown ring (right middle) ───────────────────────────────────

class RocketCooldownHud extends StatelessWidget {
  final double size;
  final int secondsLeft;

  /// 0..1, how far the next rocket has charged.
  final double progress;

  const RocketCooldownHud({
    super.key,
    required this.size,
    required this.secondsLeft,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    // The ring art sits inside 18..495 of its 512 canvas.
    final img = size * 512 / 477;
    final off = -size * 18 / 477;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Container(
            width: size * 0.9,
            height: size * 0.9,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF020A18).withValues(alpha: 0.45),
            ),
          ),
          Positioned(
            left: off,
            top: off,
            width: img,
            height: img,
            child: Opacity(
              opacity: 0.75,
              child: Image.asset('$_hud/rocket_ring_idle.png'),
            ),
          ),
          Positioned(
            left: off,
            top: off,
            width: img,
            height: img,
            child: ClipPath(
              clipper: _ArcClipper(progress.clamp(0.0, 1.0)),
              child: Image.asset('$_hud/rocket_ring_active.png'),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                '$_hud/ic_rocket.png',
                width: size * 0.32,
                height: size * 0.32,
              ),
              SizedBox(height: size * 0.03),
              Text(
                '${secondsLeft}s',
                style: TextStyle(
                  color: _textWhite,
                  fontSize: size * 0.22,
                  fontWeight: FontWeight.w600,
                  height: 1.0,
                  shadows: _glow(_fuelText),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Pie slice from 12 o'clock, clockwise.
class _ArcClipper extends CustomClipper<Path> {
  final double progress;
  _ArcClipper(this.progress);

  @override
  Path getClip(Size size) {
    final c = size.center(Offset.zero);
    final r = size.longestSide;
    if (progress >= 1) return Path()..addRect(Offset.zero & size);
    return Path()
      ..moveTo(c.dx, c.dy)
      ..arcTo(
        Rect.fromCircle(center: c, radius: r),
        -math.pi / 2,
        2 * math.pi * progress,
        false,
      )
      ..close();
  }

  @override
  bool shouldReclip(covariant _ArcClipper oldClipper) =>
      oldClipper.progress != progress;
}

// ── Controls ──────────────────────────────────────────────────────────────

/// Round move button (left or right) in the HUD's neon style.
class HudMoveButtonArt extends StatelessWidget {
  final double size;
  final int dir;
  final bool pressed;
  const HudMoveButtonArt({
    super.key,
    required this.size,
    required this.dir,
    required this.pressed,
  });

  @override
  Widget build(BuildContext context) {
    // round_button.png: circle art inside 12..245 of 256.
    final img = size * 256 / 233;
    final off = -size * 12 / 233;
    const accent = Color(0xFF39D8FF);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: accent.withValues(alpha: pressed ? 0.55 : 0.18),
                  blurRadius: pressed ? 18 : 10,
                ),
              ],
            ),
          ),
          Positioned(
            left: off,
            top: off,
            width: img,
            height: img,
            child: Opacity(
              opacity: 0.85,
              child: Image.asset('$_hud/round_button.png'),
            ),
          ),
          // Soft glow behind the chevron.
          ImageFiltered(
            imageFilter: ui.ImageFilter.blur(
              sigmaX: size * 0.05,
              sigmaY: size * 0.05,
            ),
            child: Image.asset(
              dir < 0 ? '$_hud/ic_left.png' : '$_hud/ic_right.png',
              width: size * 0.34,
              height: size * 0.34,
              color: accent.withValues(alpha: pressed ? 1.0 : 0.8),
              colorBlendMode: BlendMode.srcATop,
            ),
          ),
          Image.asset(
            dir < 0 ? '$_hud/ic_left.png' : '$_hud/ic_right.png',
            width: size * 0.34,
            height: size * 0.34,
            filterQuality: FilterQuality.medium,
            color: pressed ? Colors.white.withValues(alpha: 0.35) : null,
            colorBlendMode: pressed ? BlendMode.srcATop : null,
          ),
        ],
      ),
    );
  }
}

/// Red fire button art.
class HudFireButtonArt extends StatelessWidget {
  final double size;
  final bool pressed;
  const HudFireButtonArt({
    super.key,
    required this.size,
    required this.pressed,
  });

  @override
  Widget build(BuildContext context) {
    const red = Color(0xFFFF3B3B);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: red.withValues(alpha: pressed ? 0.7 : 0.3),
            blurRadius: pressed ? 24 : 12,
          ),
        ],
      ),
      child: Image.asset(
        '$_hud/fire_button.png',
        color: pressed ? Colors.white.withValues(alpha: 0.18) : null,
        colorBlendMode: pressed ? BlendMode.srcATop : null,
      ),
    );
  }
}
