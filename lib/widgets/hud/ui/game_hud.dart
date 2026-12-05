import 'dart:math' as math;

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

/// Rocket timer like the reference: thin segmented outer ring, a thick
/// cyan arc that fills clockwise as the next rocket charges, a thin inner
/// ring, the rocket icon and the seconds left.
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
    final k = size / 140; // reference ring is 140 px wide
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RocketRingPainter(progress.clamp(0.0, 1.0)),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                '$_hud/ic_rocket.png',
                width: 38 * k,
                height: 38 * k,
              ),
              SizedBox(height: 4 * k),
              Text(
                '${secondsLeft}s',
                style: TextStyle(
                  color: _textWhite,
                  fontSize: 30 * k,
                  fontWeight: FontWeight.w600,
                  height: 1.0,
                  shadows: _glow(_fuelText),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RocketRingPainter extends CustomPainter {
  final double progress;
  _RocketRingPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 140;
    final c = size.center(Offset.zero);
    Rect circle(double r) => Rect.fromCircle(center: c, radius: r * k);
    const top = -math.pi / 2;

    // Dark glass behind the text.
    canvas.drawCircle(
      c,
      56 * k,
      Paint()..color = const Color(0xFF020A18).withValues(alpha: 0.45),
    );

    // Outer thin ring in four segments (gaps at 12, 3, 6 and 9 o'clock).
    final outer = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2 * k
      ..color = const Color(0xFF2B83C6).withValues(alpha: 0.8);
    const gap = 0.07;
    for (int i = 0; i < 4; i++) {
      canvas.drawArc(
        circle(68),
        top + i * math.pi / 2 + gap,
        math.pi / 2 - gap * 2,
        false,
        outer,
      );
    }

    // Track of the charge band.
    canvas.drawArc(
      circle(62),
      0,
      math.pi * 2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9 * k
        ..color = const Color(0xFF0E3556).withValues(alpha: 0.45),
    );

    // Inner thin ring.
    canvas.drawCircle(
      c,
      55 * k,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6 * k
        ..color = const Color(0xFF1F6FA8).withValues(alpha: 0.85),
    );

    // Charge arc with glow.
    if (progress > 0) {
      final sweep = math.pi * 2 * progress;
      canvas.drawArc(
        circle(62),
        top,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 12 * k
          ..color = const Color(0xFF22D3FF).withValues(alpha: 0.45)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 4 * k),
      );
      canvas.drawArc(
        circle(62),
        top,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 9.5 * k
          ..color = const Color(0xFF26D9FF),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RocketRingPainter old) =>
      old.progress != progress;
}

// ── Controls ──────────────────────────────────────────────────────────────

/// Move pad from the HUD pack (hareket_joystick). Only left/right move the
/// ship; [activeDir] lights up the side that is held.
class HudJoystickArt extends StatelessWidget {
  final double width;
  final int activeDir;
  const HudJoystickArt({
    super.key,
    required this.width,
    required this.activeDir,
  });

  @override
  Widget build(BuildContext context) {
    final h = width * 105 / 107;
    const accent = Color(0xFF39D8FF);
    return SizedBox(
      width: width,
      height: h,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (activeDir != 0)
            Positioned(
              left: activeDir < 0 ? width * 0.02 : width * 0.62,
              top: h * 0.32,
              width: width * 0.36,
              height: h * 0.36,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.75),
                      blurRadius: width * 0.18,
                    ),
                  ],
                ),
              ),
            ),
          Positioned.fill(child: Image.asset('$_hud/move_joystick.png')),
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
            color: red.withValues(alpha: pressed ? 0.7 : 0.0),
            blurRadius: pressed ? size * 0.3 : 0,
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
