import 'package:pod_fighter/services/game_settings.dart';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';

import '../vfx/vfx_textures.dart';

/// Rich, scrolling deep-space backdrop for the game screen.
///
/// Layers (back to front):
///  1. Clean dark-blue space gradient.
///  2. The nebula texture (assets/images/level-bg/nebula-bg.jpg) as a faint
///     hint only, scrolling slowly and tiling vertically — kept dim so the
///     scene reads sharp and uncluttered.
///  3. Crisp pinpoint dust stars plus three parallax star layers with a
///     small glow and twinkle.
///
/// [cameraX] (0..1) gives a subtle horizontal parallax; [speed] scales the
/// scroll speed (0 = frozen); [active] pauses scrolling while false.
class SpaceBackground extends StatefulWidget {
  final double cameraX;
  final double speed;
  final bool active;

  const SpaceBackground({
    super.key,
    this.cameraX = 0.5,
    this.speed = 1.0,
    this.active = true,
  });

  @override
  State<SpaceBackground> createState() => _SpaceBackgroundState();
}

class _Star {
  final double x; // 0..1
  final double y; // 0..1
  final double size;
  final double phase;
  final double twinkle;
  final Color color;
  const _Star(this.x, this.y, this.size, this.phase, this.twinkle, this.color);
}

class _SpaceBackgroundState extends State<SpaceBackground>
    with SingleTickerProviderStateMixin {
  static const String _nebulaAsset = 'assets/images/level-bg/nebula-bg.jpg';
  static ui.Image? _nebula; // cached across game sessions

  late final Ticker _ticker;
  final _BgState _state = _BgState();
  Duration _last = Duration.zero;
  late final List<List<_Star>> _layers;

  @override
  void initState() {
    super.initState();
    final rnd = Random(2205);
    const palette = [
      Color(0xFFFFFFFF),
      Color(0xFFCFE6FF),
      Color(0xFF9CCBFF),
      Color(0xFFFFF1C9),
      Color(0xFFFFC98A),
    ];
    List<_Star> make(int n, double minS, double maxS) => List.generate(n, (_) {
      final c =
          palette[min(rnd.nextInt(palette.length + 3), palette.length - 1)];
      return _Star(
        rnd.nextDouble(),
        rnd.nextDouble(),
        minS + rnd.nextDouble() * (maxS - minS),
        rnd.nextDouble() * pi * 2,
        0.8 + rnd.nextDouble() * 2.4,
        c,
      );
    });
    _layers = [make(70, 0.7, 1.3), make(36, 1.1, 2.0), make(14, 1.8, 3.0)];
    _state.layers = _layers;
    _state.dust = List.generate(
      160,
      (_) => Offset(rnd.nextDouble(), rnd.nextDouble()),
    );

    VfxTextures.ensureLoaded().then((_) {
      if (mounted) _state.notify();
    });
    if (_nebula == null) {
      _loadNebula();
    } else {
      _state.nebula = _nebula;
    }
    _ticker = createTicker(_onTick)..start();
  }

  Future<void> _loadNebula() async {
    try {
      final data = await rootBundle.load(_nebulaAsset);
      final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      final frame = await codec.getNextFrame();
      _nebula = frame.image;
      if (mounted) {
        _state.nebula = _nebula;
        _state.notify();
      }
    } catch (_) {
      // Missing asset: the painter falls back to a dark gradient.
    }
  }

  void _onTick(Duration elapsed) {
    final dt = ((elapsed - _last).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _last = elapsed;
    _state.time += dt;
    if (widget.active) _state.scroll += dt * widget.speed;
    _state.cameraX = widget.cameraX;
    _state.notify();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        painter: _SpaceBackgroundPainter(_state),
        size: Size.infinite,
      ),
    );
  }
}

class _BgState extends ChangeNotifier {
  ui.Image? nebula;
  List<List<_Star>> layers = const [];
  List<Offset> dust = const [];
  double time = 0;
  double scroll = 0; // seconds of scrolling at speed 1
  double cameraX = 0.5;
  void notify() => notifyListeners();
}

class _SpaceBackgroundPainter extends CustomPainter {
  final _BgState s;
  _SpaceBackgroundPainter(this.s) : super(repaint: s);

  static final Paint _imgPaint = Paint()..filterQuality = FilterQuality.medium;
  static final Paint _dustPaint = Paint()
    ..strokeCap = StrokeCap.round
    ..strokeWidth = 1.1;
  static final Paint _starPaint = Paint()
    ..filterQuality = FilterQuality.low
    ..blendMode = BlendMode.plus;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.linear(
          rect.topCenter,
          rect.bottomCenter,
          const [Color(0xFF02040E), Color(0xFF050A1E), Color(0xFF02030A)],
          const [0.0, 0.55, 1.0],
        ),
    );

    final cx = s.cameraX - 0.5;
    final img = s.nebula;
    // Grafik Kalitesi: 0 low, 1 medium, 2 high.
    final q = GameSettings.instance.graphicsQuality;
    if (img != null) {
      // Faint nebula hint: one dim layer only (no blurry overlays).
      _imgPaint.color = const Color(0x52FFFFFF);
      _drawTiled(
        canvas,
        size,
        img,
        speedPx: 14,
        parallax: cx * size.width * -0.05,
        paint: _imgPaint,
        mirror: false,
      );
    }

    // Crisp pinpoint dust stars (no glow).
    if (s.dust.isNotEmpty) {
      final dy = s.scroll * 18;
      final px = cx * size.width * -0.03;
      final pts = <Offset>[];
      for (final d in s.dust) {
        pts.add(
          Offset(
            (d.dx * size.width + px) % size.width,
            (d.dy * size.height + dy) % size.height,
          ),
        );
      }
      _dustPaint.color = const Color(0x99D6E6FF);
      canvas.drawPoints(ui.PointMode.points, pts, _dustPaint);
    }

    // Stars
    final glow = VfxTextures.glow;
    if (glow == null) return;
    const speeds = [10.0, 26.0, 60.0];
    const parallax = [0.02, 0.05, 0.1];
    final xf = <double>[];
    final rects = <double>[];
    final cols = <int>[];
    for (int li = 0; li < s.layers.length; li++) {
      final layer = s.layers[li];
      final dy = s.scroll * speeds[li];
      final px = cx * size.width * -parallax[li];
      for (int si = 0; si < layer.length; si++) {
        // Low quality: half of the stars, no halos or flares.
        if (q == 0 && si.isOdd) continue;
        final st = layer[si];
        final y = (st.y * size.height + dy) % size.height;
        final x = (st.x * size.width + px) % size.width;
        final tw = 0.65 + 0.35 * sin(s.time * st.twinkle + st.phase);
        final a = (tw * (0.55 + 0.15 * li)).clamp(0.0, 1.0);
        // Halo
        if (q > 0) {
          final haloR = st.size * 2.6;
          _add(
            xf,
            rects,
            cols,
            x,
            y,
            haloR / 32,
            st.color.withValues(alpha: a * 0.3),
          );
        }
        // Core
        _add(
          xf,
          rects,
          cols,
          x,
          y,
          st.size / 32 * 1.25,
          st.color.withValues(alpha: a),
        );
        // Cross flare on the brightest stars
        if (q == 2 && li == 2 && tw > 0.85) {
          _add(
            xf,
            rects,
            cols,
            x,
            y,
            st.size * 7 / 32,
            st.color.withValues(alpha: (tw - 0.85) * 1.4),
          );
        }
      }
    }
    if (cols.isNotEmpty) {
      canvas.drawRawAtlas(
        glow,
        Float32List.fromList(xf),
        Float32List.fromList(rects),
        Int32List.fromList(cols),
        BlendMode.modulate,
        null,
        _starPaint,
      );
    }
  }

  void _add(
    List<double> xf,
    List<double> rects,
    List<int> cols,
    double x,
    double y,
    double scale,
    Color c,
  ) {
    xf
      ..add(scale)
      ..add(0)
      ..add(x - scale * 32)
      ..add(y - scale * 32);
    rects
      ..add(0)
      ..add(0)
      ..add(64)
      ..add(64);
    cols.add(c.toARGB32());
  }

  void _drawTiled(
    Canvas canvas,
    Size size,
    ui.Image img, {
    required double speedPx,
    required double parallax,
    required Paint paint,
    required bool mirror,
    double yOffsetFrac = 0,
  }) {
    final margin = size.width * 0.08;
    final drawW = size.width + margin * 2;
    final scale = drawW / img.width;
    final drawH = img.height * scale;
    final offset = (s.scroll * speedPx + yOffsetFrac * drawH) % drawH;
    final src = Rect.fromLTWH(
      0,
      0,
      img.width.toDouble(),
      img.height.toDouble(),
    );
    canvas.save();
    if (mirror) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    for (double top = offset - drawH; top < size.height; top += drawH) {
      final dst = Rect.fromLTWH(-margin + parallax, top, drawW, drawH);
      canvas.drawImageRect(img, src, dst, paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SpaceBackgroundPainter oldDelegate) =>
      oldDelegate.s != s;
}
