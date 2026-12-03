import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Procedurally rendered, white sprite textures used by the VFX renderer.
///
/// All textures are white (or grayscale) so they can be tinted per sprite
/// with `drawRawAtlas(..., BlendMode.modulate)`. They are generated once at
/// startup; [ready] stays false until [ensureLoaded] completes.
class VfxTextures {
  VfxTextures._();

  /// 64x64 soft radial glow (bright centre, long falloff).
  static ui.Image? glow;

  /// 128x128 soft, lumpy smoke puff.
  static ui.Image? smoke;

  /// 32x128 elongated plasma glow, vertically symmetric.
  static ui.Image? bolt;

  /// 16x96 bright capsule core; brightest at the top, fading downward.
  static ui.Image? boltCore;

  /// 32x96 tapered flame; anchored at the top, pointing down.
  static ui.Image? flame;

  static Future<void>? _loading;

  static bool get ready =>
      glow != null &&
      smoke != null &&
      bolt != null &&
      boltCore != null &&
      flame != null;

  static Future<void> ensureLoaded() => _loading ??= _load();

  static Future<void> _load() async {
    glow = await _render(64, 64, (c, s) {
      final paint = Paint()
        ..shader = ui.Gradient.radial(
          const Offset(32, 32),
          32,
          const [
            Color(0xFFFFFFFF),
            Color(0xCCFFFFFF),
            Color(0x66FFFFFF),
            Color(0x22FFFFFF),
            Color(0x00FFFFFF),
          ],
          const [0.0, 0.15, 0.38, 0.7, 1.0],
        );
      c.drawRect(Offset.zero & s, paint);
    });

    smoke = await _render(128, 128, (c, s) {
      final rnd = Random(42);
      for (int i = 0; i < 22; i++) {
        final a = rnd.nextDouble() * pi * 2;
        final d = rnd.nextDouble() * 24;
        final r = 12 + rnd.nextDouble() * 18;
        final center = Offset(64 + cos(a) * d, 64 + sin(a) * d);
        final shade = 190 + rnd.nextInt(65);
        final paint = Paint()
          ..shader = ui.Gradient.radial(center, r, [
            Color.fromARGB(46, shade, shade, shade),
            Color.fromARGB(20, shade, shade, shade),
            Color.fromARGB(0, shade, shade, shade),
          ], const [0.0, 0.5, 1.0])
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
        c.drawCircle(center, r, paint);
      }
    });

    bolt = await _render(32, 128, (c, s) {
      c.translate(16, 64);
      c.scale(1, 4);
      final paint = Paint()
        ..shader = ui.Gradient.radial(
          Offset.zero,
          16,
          const [
            Color(0xFFFFFFFF),
            Color(0x99FFFFFF),
            Color(0x2EFFFFFF),
            Color(0x00FFFFFF),
          ],
          const [0.0, 0.2, 0.55, 1.0],
        );
      c.drawCircle(Offset.zero, 16, paint);
    });

    boltCore = await _render(16, 96, (c, s) {
      final rect = RRect.fromLTRBR(4, 2, 12, 94, const Radius.circular(4));
      final paint = Paint()
        ..shader = ui.Gradient.linear(
          const Offset(0, 2),
          const Offset(0, 94),
          const [Color(0xFFFFFFFF), Color(0xEEFFFFFF), Color(0x00FFFFFF)],
          const [0.0, 0.35, 1.0],
        )
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5);
      c.drawRRect(rect, paint);
    });

    flame = await _render(32, 96, (c, s) {
      c.translate(16, 10);
      c.scale(1, 5.4);
      final paint = Paint()
        ..shader = ui.Gradient.radial(
          Offset.zero,
          16,
          const [
            Color(0xFFFFFFFF),
            Color(0xCCFFFFFF),
            Color(0x40FFFFFF),
            Color(0x00FFFFFF),
          ],
          const [0.0, 0.18, 0.5, 1.0],
        );
      // Only the lower half: the flame hangs below the nozzle.
      c.clipRect(const Rect.fromLTRB(-16, -2, 16, 17));
      c.drawCircle(Offset.zero, 16, paint);
    });
  }

  static Future<ui.Image> _render(
    int w,
    int h,
    void Function(Canvas canvas, Size size) draw,
  ) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    draw(canvas, Size(w.toDouble(), h.toDouble()));
    final picture = recorder.endRecording();
    final image = await picture.toImage(w, h);
    picture.dispose();
    return image;
  }
}
