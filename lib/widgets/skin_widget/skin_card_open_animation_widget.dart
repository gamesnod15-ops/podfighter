import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

/// Kapalı skin kartının açılış animasyonu.
///
/// Akış: kart mavi platformun üstünde belirir ve süzülür → dokununca çerçeve
/// ısınır, etrafında enerji halkası döner → ortada nadirlik renginde ışık
/// patlaması olur → çerçeve parçalanıp dağılır, skin ışınların içinden büyür
/// → "SKİNİ AL" ile kapanır.
class SkinCardOpenAnimationWidget extends StatefulWidget {
  /// Nadirlik rengi; çerçeve, amblem ve ışık patlaması bu renkte olur.
  final Color accentColor;
  final String skinAsset;
  final String skinName;
  final bool autoPlay;
  final VoidCallback? onAnimationEnd;

  const SkinCardOpenAnimationWidget({
    super.key,
    required this.accentColor,
    required this.skinAsset,
    required this.skinName,
    this.autoPlay = false,
    this.onAnimationEnd,
  });

  /// Kart tipine göre ışık rengi.
  static Color accentForCardType(String cardType) {
    switch (cardType) {
      case 'elementary':
        return const Color(0xFFFFB627); // altın
      case 'legendary':
        return const Color(0xFF38C6FF); // mavi
      case 'supernova':
        return const Color(0xFF4CFF6A); // yeşil
      case 'normal':
      default:
        return const Color(0xFFD5DEE8); // gümüş
    }
  }

  @override
  State<SkinCardOpenAnimationWidget> createState() =>
      _SkinCardOpenAnimationWidgetState();
}

enum _Phase { intro, idle, opening, revealed, dismissing }

class _Fragment {
  final Alignment corner;
  final Offset dir;
  final double spin;
  _Fragment(this.corner, this.dir, this.spin);
}

class _Spark {
  final double angle;
  final double speed;
  final double size;
  final double delay;
  _Spark(this.angle, this.speed, this.size, this.delay);
}

const double _cardW = 200;
const double _cardH = 262;

class _SkinCardOpenAnimationWidgetState
    extends State<SkinCardOpenAnimationWidget>
    with TickerProviderStateMixin {
  static const double _stageW = 360;
  static const double _stageH = 470;
  // Kartın merkezi sahnenin ortasından biraz yukarıda, platform altta.
  static const double _cardCenterY = -30;
  static const double _platformY = 150;

  static const Duration _autoOpenDelay = Duration(milliseconds: 650);
  static const Duration _autoDismissDelay = Duration(milliseconds: 900);

  late final AnimationController _intro;
  late final AnimationController _loop; // süzülme, halka ve ışın dönüşü
  late final AnimationController _open;
  late final AnimationController _dismiss;

  late final List<_Fragment> _fragments;
  late final List<_Spark> _sparks;

  _Phase _phase = _Phase.intro;

  @override
  void initState() {
    super.initState();
    final rng = Random();
    _fragments = [
      for (final a in const [
        Alignment.topLeft,
        Alignment.topRight,
        Alignment.bottomLeft,
        Alignment.bottomRight,
      ])
        _Fragment(
          a,
          Offset(a.x, a.y * 1.1) * (0.9 + rng.nextDouble() * 0.3),
          (rng.nextDouble() - 0.5) * 1.2,
        ),
    ];
    _sparks = List.generate(
      34,
      (_) => _Spark(
        rng.nextDouble() * 2 * pi,
        120 + rng.nextDouble() * 170,
        1.5 + rng.nextDouble() * 3,
        rng.nextDouble() * 0.25,
      ),
    );

    _loop = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4000),
    )..repeat();

    _intro = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _intro.addStatusListener((s) {
      if (s != AnimationStatus.completed || !mounted) return;
      setState(() => _phase = _Phase.idle);
      if (widget.autoPlay) {
        _schedule(_autoOpenDelay, _Phase.idle, _startOpening);
      }
    });

    _open = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    );
    _open.addStatusListener((s) {
      if (s != AnimationStatus.completed || !mounted) return;
      setState(() => _phase = _Phase.revealed);
      if (widget.autoPlay) {
        _schedule(_autoDismissDelay, _Phase.revealed, _startDismiss);
      }
    });

    _dismiss = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
    _dismiss.addStatusListener((s) {
      if (s == AnimationStatus.completed && mounted) {
        widget.onAnimationEnd?.call();
      }
    });

    _intro.forward();
  }

  @override
  void dispose() {
    _intro.dispose();
    _loop.dispose();
    _open.dispose();
    _dismiss.dispose();
    super.dispose();
  }

  void _schedule(Duration d, _Phase expected, VoidCallback action) {
    unawaited(
      Future<void>.delayed(d, () {
        if (!mounted || _phase != expected) return;
        action();
      }),
    );
  }

  void _onTap() {
    if (_phase == _Phase.idle) {
      _startOpening();
    } else if (_phase == _Phase.revealed) {
      _startDismiss();
    }
  }

  void _startOpening() {
    if (!mounted || _phase != _Phase.idle) return;
    setState(() => _phase = _Phase.opening);
    _open.forward(from: 0);
  }

  void _startDismiss() {
    if (!mounted || _phase != _Phase.revealed) return;
    setState(() => _phase = _Phase.dismissing);
    _dismiss.forward(from: 0);
  }

  /// Açılış zaman çizelgesinde [a]..[b] aralığını 0..1'e çevirir.
  double _seg(double t, double a, double b, [Curve c = Curves.linear]) {
    if (t <= a) return 0;
    if (t >= b) return 1;
    return c.transform((t - a) / (b - a));
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.autoPlay ? null : _onTap,
      child: AnimatedBuilder(
        animation: Listenable.merge([_intro, _loop, _open, _dismiss]),
        builder: (context, _) => _buildStage(),
      ),
    );
  }

  Widget _buildStage() {
    final accent = widget.accentColor;
    final loopV = _loop.value;
    final open = _phase == _Phase.opening
        ? _open.value
        : (_phase == _Phase.revealed || _phase == _Phase.dismissing)
        ? 1.0
        : 0.0;
    final dismissT = _phase == _Phase.dismissing ? _dismiss.value : 0.0;
    final fadeOut = 1.0 - Curves.easeIn.transform(dismissT);

    // Aşamalar
    final charge = _seg(open, 0.0, 0.34, Curves.easeIn); // çerçeve ısınır
    final swirl = _seg(open, 0.04, 0.30); // enerji halkası belirir
    final swirlOut = _seg(open, 0.36, 0.48); // halka söner
    final burst = _seg(open, 0.28, 0.42, Curves.easeOutCubic); // patlama
    final breakT = _seg(open, 0.40, 0.80, Curves.easeOutCubic); // parçalanma
    final skinIn = _seg(open, 0.44, 0.86, Curves.elasticOut);
    final skinFade = _seg(open, 0.44, 0.56);
    final settle = _seg(open, 0.55, 1.0, Curves.easeOut); // ışınlar yatışır

    final introT = Curves.easeOutBack.transform(_intro.value);
    final bob = sin(loopV * 2 * pi * 2) * 6 * (1 - charge);
    final shake = _phase == _Phase.opening && open < 0.34
        ? sin(open * 160) * 4 * charge
        : 0.0;
    final idlePulse = 0.5 + 0.5 * sin(loopV * 2 * pi * 3);

    // Işın şiddeti: patlamada tepe yapar, sonra hale olarak kalır.
    final rays = burst * (1.0 - 0.55 * settle);
    final flash = burst * (1.0 - _seg(open, 0.42, 0.62));

    final cardVisible =
        _phase == _Phase.intro || _phase == _Phase.idle || open < 0.42;
    final skinVisible = open > 0.44;

    final cardCenter = Offset(shake, _cardCenterY + bob);

    return SizedBox(
      width: _stageW,
      height: _stageH,
      child: Opacity(
        opacity: fadeOut.clamp(0.0, 1.0),
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            // Mavi holografik platform
            Transform.translate(
              offset: const Offset(0, _platformY),
              child: Opacity(
                opacity: _intro.value.clamp(0.0, 1.0),
                child: CustomPaint(
                  size: const Size(300, 90),
                  painter: _PlatformPainter(
                    t: loopV,
                    boost: charge * (1 - settle * 0.6),
                  ),
                ),
              ),
            ),
            // Dönen ışınlar (patlama ve sonrasındaki hale)
            if (rays > 0.001)
              Transform.translate(
                offset: const Offset(0, _cardCenterY),
                child: CustomPaint(
                  size: const Size(_stageW * 1.3, _stageW * 1.3),
                  painter: _RaysPainter(
                    color: accent,
                    intensity: rays,
                    rotation: loopV * 2 * pi * 0.25,
                    reach: 0.55 + 0.45 * burst,
                  ),
                ),
              ),
            // Kapalı kart
            if (cardVisible)
              Transform.translate(
                offset: cardCenter,
                child: Transform.scale(
                  scale: _phase == _Phase.intro ? introT : 1.0 + 0.05 * charge,
                  child: _ClosedCard(
                    accent: accent,
                    glow: 0.35 + 0.25 * idlePulse * (1 - charge) + charge,
                    heat: max(charge * 0.35, burst),
                  ),
                ),
              ),
            // Parçalanıp dağılan çerçeve
            if (open >= 0.40 && breakT < 1)
              for (final f in _fragments)
                _buildFragment(f, breakT, accent, cardCenter),
            // Kıvılcımlar
            if (open > 0.36 && open < 0.95)
              Transform.translate(
                offset: const Offset(0, _cardCenterY),
                child: CustomPaint(
                  size: const Size(_stageW, _stageW),
                  painter: _SparksPainter(
                    sparks: _sparks,
                    t: _seg(open, 0.36, 0.95),
                    color: accent,
                  ),
                ),
              ),
            // Kartın etrafında dönen enerji halkası
            if (swirl > 0 && swirlOut < 1)
              Transform.translate(
                offset: cardCenter,
                child: CustomPaint(
                  size: const Size(_cardW * 1.7, _cardH),
                  painter: _SwirlPainter(
                    color: accent,
                    angle: open * 2 * pi * 3.2,
                    opacity: swirl * (1 - swirlOut),
                  ),
                ),
              ),
            // Merkez parlaması
            if (flash > 0.001)
              Transform.translate(
                offset: const Offset(0, _cardCenterY),
                child: _Flash(color: accent, t: flash),
              ),
            // Skin
            if (skinVisible)
              Transform.translate(
                offset: Offset(
                  0,
                  _cardCenterY + sin(loopV * 2 * pi * 2) * 5 * settle,
                ),
                child: Opacity(
                  opacity: skinFade,
                  child: Transform.scale(
                    scale: 0.2 + 0.8 * skinIn,
                    child: Image.asset(
                      widget.skinAsset,
                      width: 190,
                      height: 190,
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.medium,
                    ),
                  ),
                ),
              ),
            // Alt yazılar
            if (_phase == _Phase.idle)
              Transform.translate(
                offset: Offset(0, _platformY + 70 + bob * 0.3),
                child: _GlowLabel(
                  text: 'KARTI AÇ',
                  colors: const [
                    Color(0xFFFFD700),
                    Color(0xFFFFFFFF),
                    Color(0xFFFFAA00),
                  ],
                  glow: const Color(0xFFFFC400),
                  pulse: idlePulse,
                ),
              ),
            if (_phase == _Phase.revealed || _phase == _Phase.dismissing)
              Transform.translate(
                offset: const Offset(0, _platformY + 40),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.skinName,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.5,
                        shadows: [Shadow(color: accent, blurRadius: 12)],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _GlowLabel(
                      text: 'SKİNİ AL',
                      colors: [
                        Color.lerp(accent, Colors.white, 0.2)!,
                        Colors.white,
                        accent,
                      ],
                      glow: accent,
                      pulse: idlePulse,
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildFragment(
    _Fragment f,
    double t,
    Color accent,
    Offset cardCenter,
  ) {
    const halfW = _cardW / 2;
    const halfH = _cardH / 2;
    final opacity = (1 - t * 1.15).clamp(0.0, 1.0);
    final local = Offset(f.corner.x * halfW / 2, f.corner.y * halfH / 2);
    return Transform.translate(
      offset: cardCenter + local + f.dir * (150 * t),
      child: Transform.rotate(
        angle: f.spin * t,
        child: Opacity(
          opacity: opacity,
          child: SizedBox(
            width: halfW,
            height: halfH,
            child: ClipRect(
              child: OverflowBox(
                minWidth: _cardW,
                maxWidth: _cardW,
                minHeight: _cardH,
                maxHeight: _cardH,
                alignment: f.corner,
                child: _ClosedCard(
                  accent: accent,
                  glow: 1.0,
                  heat: 1.0,
                  frameOnly: true,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Kapalı kart: koyu zemin, nadirlik renginde neon çerçeve, kanatlı amblem.
// -----------------------------------------------------------------------------
class _ClosedCard extends StatelessWidget {
  final Color accent;
  final double glow; // çerçeve parlaklığı
  final double heat; // iç kısmın ışıkla dolması 0..1
  final bool frameOnly;

  const _ClosedCard({
    required this.accent,
    required this.glow,
    required this.heat,
    this.frameOnly = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: _cardW,
      height: _cardH,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size(_cardW, _cardH),
            painter: _CardFramePainter(
              accent: accent,
              glow: glow,
              heat: heat,
              frameOnly: frameOnly,
            ),
          ),
          if (!frameOnly)
            Opacity(
              opacity: (1 - heat * 1.4).clamp(0.0, 1.0),
              child: ColorFiltered(
                colorFilter: ColorFilter.mode(
                  Color.lerp(accent, Colors.white, 0.3)!,
                  BlendMode.modulate,
                ),
                child: Image.asset(
                  'assets/images/skin-collection/card_emblem.png',
                  width: 92,
                  height: 74,
                  filterQuality: FilterQuality.medium,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

Path _chamferRect(Rect r, double c) {
  return Path()
    ..moveTo(r.left + c, r.top)
    ..lineTo(r.right - c, r.top)
    ..lineTo(r.right, r.top + c)
    ..lineTo(r.right, r.bottom - c)
    ..lineTo(r.right - c, r.bottom)
    ..lineTo(r.left + c, r.bottom)
    ..lineTo(r.left, r.bottom - c)
    ..lineTo(r.left, r.top + c)
    ..close();
}

class _CardFramePainter extends CustomPainter {
  final Color accent;
  final double glow;
  final double heat;
  final bool frameOnly;

  _CardFramePainter({
    required this.accent,
    required this.glow,
    required this.heat,
    required this.frameOnly,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final outer = Rect.fromLTWH(6, 6, size.width - 12, size.height - 12);
    final inner = outer.deflate(13);
    final outerPath = _chamferRect(outer, 16);
    final innerPath = _chamferRect(inner, 9);
    final g = glow.clamp(0.0, 1.5);
    final light = Color.lerp(accent, Colors.white, 0.45)!;

    // Dış hale
    canvas.drawPath(
      outerPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..color = accent.withValues(alpha: (0.25 + 0.4 * g).clamp(0.0, 1.0))
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 10 + 10 * g),
    );

    if (!frameOnly) {
      // Koyu zemin
      canvas.drawPath(
        innerPath,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0E1420), Color(0xFF05080E), Color(0xFF111826)],
          ).createShader(inner),
      );
      canvas.save();
      canvas.clipPath(innerPath);
      // Hafif çapraz yansıma
      canvas.drawPath(
        Path()
          ..moveTo(inner.left, inner.top + inner.height * 0.30)
          ..lineTo(inner.left + inner.width * 0.55, inner.top)
          ..lineTo(inner.left + inner.width * 0.75, inner.top)
          ..lineTo(inner.left, inner.top + inner.height * 0.48)
          ..close(),
        Paint()..color = Colors.white.withValues(alpha: 0.035),
      );
      // Amblemin arkasındaki daire
      canvas.drawCircle(
        inner.center,
        inner.width * 0.36,
        Paint()
          ..color = accent.withValues(alpha: (0.06 + 0.06 * g).clamp(0.0, 1.0))
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );
      // Isınma: iç kısım ışıkla dolar
      if (heat > 0) {
        final h = heat.clamp(0.0, 1.0);
        canvas.drawRect(
          inner,
          Paint()
            ..shader =
                RadialGradient(
                  colors: [
                    Colors.white.withValues(alpha: h),
                    light.withValues(alpha: h * 0.95),
                    accent.withValues(alpha: h * 0.55),
                  ],
                  stops: const [0.0, 0.45, 1.0],
                ).createShader(
                  Rect.fromCircle(
                    center: inner.center,
                    radius: inner.height * 0.6,
                  ),
                ),
        );
      }
      canvas.restore();
    }

    // Çerçeve bandı
    final band = Path.combine(PathOperation.difference, outerPath, innerPath);
    canvas.drawPath(
      band,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(accent, Colors.black, 0.55)!,
            Color.lerp(accent, Colors.black, 0.75)!,
            Color.lerp(accent, Colors.black, 0.5)!,
          ],
        ).createShader(outer),
    );
    final edgeColor = Color.lerp(
      accent,
      Colors.white,
      (0.15 + 0.35 * (g - 0.4)).clamp(0.0, 1.0),
    )!;
    canvas.drawPath(
      outerPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..color = edgeColor,
    );
    canvas.drawPath(
      innerPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..color = edgeColor,
    );
    canvas.drawPath(
      _chamferRect(inner.deflate(6), 6),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = accent.withValues(alpha: 0.35 + 0.3 * g.clamp(0.0, 1.0)),
    );
    // Köşe braketleri
    final bracket = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = light;
    const l = 26.0;
    for (final sx in [-1.0, 1.0]) {
      for (final sy in [-1.0, 1.0]) {
        final cx = sx < 0 ? outer.left : outer.right;
        final cy = sy < 0 ? outer.top : outer.bottom;
        canvas.drawPath(
          Path()
            ..moveTo(cx - sx * (16 + l), cy)
            ..lineTo(cx - sx * 16, cy)
            ..lineTo(cx, cy - sy * 16)
            ..lineTo(cx, cy - sy * (16 + l)),
          bracket,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CardFramePainter old) =>
      old.accent != accent ||
      old.glow != glow ||
      old.heat != heat ||
      old.frameOnly != frameOnly;
}

// -----------------------------------------------------------------------------
// Efekt ressamları
// -----------------------------------------------------------------------------

/// Kartın altındaki mavi holografik platform.
class _PlatformPainter extends CustomPainter {
  final double t;
  final double boost;

  _PlatformPainter({required this.t, required this.boost});

  static const Color _blue = Color(0xFF1EA7FF);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final w = size.width;
    final h = size.height;

    canvas.drawOval(
      Rect.fromCenter(center: c, width: w * 0.9, height: h * 0.75),
      Paint()
        ..color = _blue.withValues(alpha: 0.18 + 0.2 * boost)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 22),
    );
    for (var i = 0; i < 4; i++) {
      final k = 0.35 + i * 0.2;
      final pulse = 0.5 + 0.5 * sin(t * 2 * pi * 2 - i * 0.9);
      canvas.drawOval(
        Rect.fromCenter(center: c, width: w * k, height: h * k * 0.62),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = i == 1 ? 3 : 1.6
          ..color = _blue.withValues(
            alpha: (0.22 + 0.35 * pulse + 0.3 * boost).clamp(0.0, 1.0),
          )
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5),
      );
    }
    // Dönen parlak yay
    canvas.drawArc(
      Rect.fromCenter(center: c, width: w * 0.75, height: h * 0.75 * 0.62),
      t * 2 * pi,
      1.4,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = const Color(0xFF9BE3FF).withValues(alpha: 0.7)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    // Merkez ışık
    canvas.drawOval(
      Rect.fromCenter(center: c, width: 60, height: 14),
      Paint()
        ..color = const Color(
          0xFFBFEFFF,
        ).withValues(alpha: (0.5 + 0.4 * boost).clamp(0.0, 1.0))
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
  }

  @override
  bool shouldRepaint(covariant _PlatformPainter old) =>
      old.t != t || old.boost != boost;
}

/// Merkezden yayılan, dönen ışık hüzmeleri.
class _RaysPainter extends CustomPainter {
  final Color color;
  final double intensity;
  final double rotation;
  final double reach;

  _RaysPainter({
    required this.color,
    required this.intensity,
    required this.rotation,
    required this.reach,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final maxR = size.width / 2 * reach;
    final a = intensity.clamp(0.0, 1.0);

    // Yumuşak hale
    canvas.drawCircle(
      c,
      maxR * 0.75,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Color.lerp(color, Colors.white, 0.4)!.withValues(alpha: 0.75 * a),
            color.withValues(alpha: 0.35 * a),
            color.withValues(alpha: 0),
          ],
          stops: const [0.0, 0.4, 1.0],
        ).createShader(Rect.fromCircle(center: c, radius: maxR * 0.75)),
    );

    const count = 30;
    final paint = Paint()
      ..blendMode = BlendMode.plus
      ..shader = RadialGradient(
        colors: [
          Colors.white.withValues(alpha: 0.9 * a),
          color.withValues(alpha: 0.65 * a),
          color.withValues(alpha: 0),
        ],
        stops: const [0.0, 0.35, 1.0],
      ).createShader(Rect.fromCircle(center: c, radius: maxR));
    for (var i = 0; i < count; i++) {
      final ang = rotation + i * 2 * pi / count;
      final len = maxR * (i.isEven ? 1.0 : 0.68);
      final half = i % 3 == 0 ? 0.05 : 0.028;
      canvas.drawPath(
        Path()
          ..moveTo(c.dx, c.dy)
          ..lineTo(c.dx + cos(ang - half) * len, c.dy + sin(ang - half) * len)
          ..lineTo(c.dx + cos(ang + half) * len, c.dy + sin(ang + half) * len)
          ..close(),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RaysPainter old) =>
      old.intensity != intensity ||
      old.rotation != rotation ||
      old.reach != reach ||
      old.color != color;
}

/// Kartın etrafında eğik yörüngede dönen enerji şeridi.
class _SwirlPainter extends CustomPainter {
  final Color color;
  final double angle;
  final double opacity;

  _SwirlPainter({
    required this.color,
    required this.angle,
    required this.opacity,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(-0.28);
    final rect = Rect.fromCenter(
      center: Offset.zero,
      width: size.width,
      height: size.width * 0.32,
    );
    final light = Color.lerp(color, Colors.white, 0.55)!;
    for (var k = 0; k < 2; k++) {
      final start = angle + k * pi;
      for (var i = 0; i < 6; i++) {
        final a = (opacity * (1 - i / 6)).clamp(0.0, 1.0);
        canvas.drawArc(
          rect,
          start - i * 0.22,
          0.24,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = 5.0 - i * 0.6
            ..color = (i == 0 ? light : color).withValues(alpha: a)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
        );
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SwirlPainter old) =>
      old.angle != angle || old.opacity != opacity || old.color != color;
}

/// Patlamada dışa savrulan kıvılcımlar.
class _SparksPainter extends CustomPainter {
  final List<_Spark> sparks;
  final double t;
  final Color color;

  _SparksPainter({required this.sparks, required this.t, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final light = Color.lerp(color, Colors.white, 0.5)!;
    for (final s in sparks) {
      final lt = ((t - s.delay) / (1 - s.delay)).clamp(0.0, 1.0);
      if (lt <= 0 || lt >= 1) continue;
      final d = s.speed * Curves.easeOut.transform(lt);
      final dir = Offset(cos(s.angle), sin(s.angle));
      canvas.drawLine(
        c + dir * max(0.0, d - 18),
        c + dir * d,
        Paint()
          ..strokeWidth = s.size
          ..strokeCap = StrokeCap.round
          ..color = light.withValues(alpha: 1 - lt)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SparksPainter old) =>
      old.t != t || old.color != color;
}

/// Patlama anındaki beyaz-sıcak çekirdek.
class _Flash extends StatelessWidget {
  final Color color;
  final double t;

  const _Flash({required this.color, required this.t});

  @override
  Widget build(BuildContext context) {
    final size = 120 + 200 * t;
    final a = t.clamp(0.0, 1.0);
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              Colors.white.withValues(alpha: a),
              Color.lerp(color, Colors.white, 0.5)!.withValues(alpha: 0.7 * a),
              color.withValues(alpha: 0),
            ],
            stops: const [0.0, 0.35, 1.0],
          ),
        ),
      ),
    );
  }
}

class _GlowLabel extends StatelessWidget {
  final String text;
  final List<Color> colors;
  final Color glow;
  final double pulse;

  const _GlowLabel({
    required this.text,
    required this.colors,
    required this.glow,
    required this.pulse,
  });

  @override
  Widget build(BuildContext context) {
    return Transform(
      alignment: Alignment.center,
      transform: Matrix4.skewX(-0.18),
      child: ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (bounds) => LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ).createShader(bounds),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w900,
            letterSpacing: 7,
            color: Colors.white,
            shadows: [
              Shadow(
                color: glow.withValues(alpha: 0.5 + pulse * 0.5),
                blurRadius: 10 + pulse * 14,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
