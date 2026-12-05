import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Skin kartının açılış animasyonu.
///
/// Kart, koleksiyondaki görseliyle (değiştirilmeden) mavi platformun üstünde
/// süzülür. Dokununca: kart nadirlik renginde ısınıp parlar, etrafında enerji
/// halkası döner, içinde skin'in ışıktan silueti belirir → patlama: çerçeve
/// parçalara ayrılıp dışa savrulur, yumuşak ışınların içinden skin çıkar.
class SkinCardOpenAnimationWidget extends StatefulWidget {
  /// Koleksiyonda görünen kart görseli.
  final String cardAsset;

  /// Nadirlik rengi; parlama, halka ve ışınlar bu renkte olur.
  final Color accentColor;
  final String skinAsset;
  final String skinName;
  final bool autoPlay;
  final VoidCallback? onAnimationEnd;

  const SkinCardOpenAnimationWidget({
    super.key,
    required this.cardAsset,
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

/// Kartın kenar parçası (3x4 ızgaranın dış hücreleri).
class _Piece {
  final int col;
  final int row;
  final Offset dir;
  final double spin;
  final double dist;
  _Piece(this.col, this.row, this.dir, this.spin, this.dist);
}

class _Spark {
  final double angle;
  final double speed;
  final double size;
  final double delay;
  _Spark(this.angle, this.speed, this.size, this.delay);
}

// Kart PNG'si 132x168 oranında.
const double _cardW = 184;
const double _cardH = _cardW * 168 / 132;
const int _pieceCols = 3;
const int _pieceRows = 4;

class _SkinCardOpenAnimationWidgetState
    extends State<SkinCardOpenAnimationWidget>
    with TickerProviderStateMixin {
  static const double _stageW = 360;
  static const double _stageH = 470;
  static const double _cardCenterY = -30;
  static const double _platformY = 150;

  static const Duration _autoOpenDelay = Duration(milliseconds: 500);
  static const Duration _autoDismissDelay = Duration(milliseconds: 900);

  late final AnimationController _intro;
  late final AnimationController _loop;
  late final AnimationController _open;
  late final AnimationController _dismiss;

  late final List<_Piece> _pieces;
  late final List<_Spark> _sparks;

  _Phase _phase = _Phase.intro;

  @override
  void initState() {
    super.initState();
    final rng = Random();
    _pieces = [];
    for (var r = 0; r < _pieceRows; r++) {
      for (var c = 0; c < _pieceCols; c++) {
        final edge =
            r == 0 || c == 0 || r == _pieceRows - 1 || c == _pieceCols - 1;
        if (!edge) continue;
        final dx = c - (_pieceCols - 1) / 2;
        final dy = r - (_pieceRows - 1) / 2;
        final len = sqrt(dx * dx + dy * dy);
        final dir = len == 0 ? const Offset(0, -1) : Offset(dx / len, dy / len);
        _pieces.add(
          _Piece(
            c,
            r,
            dir,
            (rng.nextDouble() - 0.5) * 0.9,
            70 + rng.nextDouble() * 60,
          ),
        );
      }
    }
    _sparks = List.generate(
      30,
      (_) => _Spark(
        rng.nextDouble() * 2 * pi,
        110 + rng.nextDouble() * 160,
        1.4 + rng.nextDouble() * 2.6,
        rng.nextDouble() * 0.3,
      ),
    );

    _loop = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4000),
    )..repeat();

    _intro = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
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
      duration: const Duration(milliseconds: 3000),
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
    final light = Color.lerp(accent, Colors.white, 0.55)!;
    final loopV = _loop.value;
    final open = _phase == _Phase.opening
        ? _open.value
        : (_phase == _Phase.revealed || _phase == _Phase.dismissing)
        ? 1.0
        : 0.0;
    final dismissT = _phase == _Phase.dismissing ? _dismiss.value : 0.0;
    final fadeOut = 1.0 - Curves.easeIn.transform(dismissT);

    // --- Zaman çizelgesi (GIF'teki sıra) ---
    final glowUp = _seg(open, 0.0, 0.22, Curves.easeOut); // kenarlar parlar
    final ring = _seg(open, 0.10, 0.30); // halka belirir
    final ringOut = _seg(open, 0.42, 0.55); // halka söner
    final fill = _seg(open, 0.24, 0.42, Curves.easeIn); // içi ışıkla dolar
    final silhouette = _seg(open, 0.28, 0.42); // skin silueti
    final burst = _seg(open, 0.36, 0.48, Curves.easeOutCubic);
    final breakT = _seg(open, 0.45, 0.85, Curves.easeOutCubic);
    final skinIn = _seg(open, 0.46, 0.62, Curves.easeOut);
    final skinPop = _seg(open, 0.46, 0.75, Curves.easeOutBack);
    final settle = _seg(open, 0.62, 1.0, Curves.easeOut);

    final introT = Curves.easeOutBack.transform(_intro.value);
    final bob = sin(loopV * 2 * pi * 2) * 6 * (1 - glowUp);
    final pulse = 0.5 + 0.5 * sin(loopV * 2 * pi * 3);

    final cardCenter = Offset(0, _cardCenterY + bob);
    final cardVisible = open < 0.46;

    // Kartın arkasındaki renkli hale
    final backGlow = _phase == _Phase.intro
        ? 0.0
        : (0.18 + 0.08 * pulse) * (1 - glowUp) +
              glowUp * (0.95 + 0.05 * burst) * (1 - 0.5 * settle);
    // Işınlar: ısınırken hafif, patlamada güçlü, sonra yumuşak hale
    final rays = max(glowUp * 0.45, burst * (1 - 0.45 * settle));
    // GIF'teki dikey ışık sütunu
    final beam =
        (glowUp * (1 - ringOut) * 0.7 + burst * (1 - _seg(open, 0.5, 0.7)))
            .clamp(0.0, 1.0);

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
                  painter: _PlatformPainter(t: loopV, boost: glowUp * 0.6),
                ),
              ),
            ),
            // Arka hale
            if (backGlow > 0.001)
              Transform.translate(
                offset: cardCenter,
                child: _SoftGlow(
                  color: accent,
                  size: 300 + 120 * burst,
                  opacity: backGlow.clamp(0.0, 1.0),
                ),
              ),
            // Yumuşak ışınlar
            if (rays > 0.001)
              Transform.translate(
                offset: const Offset(0, _cardCenterY),
                child: CustomPaint(
                  size: const Size(_stageW * 1.25, _stageW * 1.25),
                  painter: _RaysPainter(
                    color: accent,
                    intensity: rays,
                    rotation: loopV * 2 * pi * 0.12,
                    reach: 0.6 + 0.4 * burst,
                  ),
                ),
              ),
            if (beam > 0.001)
              Transform.translate(
                offset: Offset(0, _cardCenterY),
                child: CustomPaint(
                  size: const Size(120, _stageH),
                  painter: _BeamPainter(color: accent, intensity: beam),
                ),
              ),
            // Halkanın arka yarısı (kartın arkasından geçer)
            if (ring > 0 && ringOut < 1)
              Transform.translate(
                offset: cardCenter,
                child: CustomPaint(
                  size: const Size(_cardW * 1.75, _cardH),
                  painter: _RingPainter(
                    color: accent,
                    angle: open * 2 * pi * 2.6,
                    opacity: ring * (1 - ringOut),
                    front: false,
                  ),
                ),
              ),
            // Kart (orijinal görsel)
            if (cardVisible)
              Transform.translate(
                offset: cardCenter,
                child: Transform.scale(
                  scale: _phase == _Phase.intro ? introT : 1.0 + 0.04 * glowUp,
                  child: _GlowingCard(
                    asset: widget.cardAsset,
                    accent: accent,
                    edgeGlow: glowUp,
                    fill: fill,
                    idlePulse: _phase == _Phase.idle ? pulse : 0,
                  ),
                ),
              ),
            // Kartın içinde beliren ışıktan skin silueti
            if (silhouette > 0 && skinIn < 1)
              Transform.translate(
                offset: cardCenter,
                child: Opacity(
                  opacity: (silhouette * (1 - skinIn)).clamp(0.0, 1.0),
                  child: ImageFiltered(
                    imageFilter: ui.ImageFilter.blur(sigmaX: 3, sigmaY: 3),
                    child: ColorFiltered(
                      colorFilter: ColorFilter.mode(
                        Color.lerp(light, Colors.white, 0.5)!,
                        BlendMode.srcIn,
                      ),
                      child: Image.asset(
                        widget.skinAsset,
                        width: 150,
                        height: 150,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ),
              ),
            // Parçalanan çerçeve
            if (open >= 0.45 && breakT < 1)
              for (final p in _pieces)
                _buildPiece(p, breakT, accent, cardCenter),
            // Kıvılcımlar
            if (open > 0.40 && open < 0.98)
              Transform.translate(
                offset: const Offset(0, _cardCenterY),
                child: CustomPaint(
                  size: const Size(_stageW, _stageW),
                  painter: _SparksPainter(
                    sparks: _sparks,
                    t: _seg(open, 0.40, 0.98),
                    color: accent,
                  ),
                ),
              ),
            // Skin
            if (skinIn > 0)
              Transform.translate(
                offset: Offset(
                  0,
                  _cardCenterY + sin(loopV * 2 * pi * 2) * 4 * settle,
                ),
                child: Opacity(
                  opacity: skinIn,
                  child: Transform.scale(
                    scale: 0.78 + 0.22 * skinPop,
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
            // Halkanın ön yarısı
            if (ring > 0 && ringOut < 1)
              Transform.translate(
                offset: cardCenter,
                child: CustomPaint(
                  size: const Size(_cardW * 1.75, _cardH),
                  painter: _RingPainter(
                    color: accent,
                    angle: open * 2 * pi * 2.6,
                    opacity: ring * (1 - ringOut),
                    front: true,
                  ),
                ),
              ),
            // Patlama anındaki parlama
            if (burst > 0 && open < 0.62)
              Transform.translate(
                offset: const Offset(0, _cardCenterY),
                child: _SoftGlow(
                  color: Colors.white,
                  size: 140 + 160 * burst,
                  opacity: (burst * (1 - _seg(open, 0.46, 0.62)) * 0.9).clamp(
                    0.0,
                    1.0,
                  ),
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
                      colors: [light, Colors.white, accent],
                      glow: accent,
                      pulse: pulse,
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildPiece(_Piece p, double t, Color accent, Offset cardCenter) {
    const pw = _cardW / _pieceCols;
    const ph = _cardH / _pieceRows;
    final local = Offset(
      (p.col + 0.5) * pw - _cardW / 2,
      (p.row + 0.5) * ph - _cardH / 2,
    );
    final opacity = (1 - t * 1.1).clamp(0.0, 1.0);
    return Transform.translate(
      offset: cardCenter + local + p.dir * (p.dist * t),
      child: Transform.rotate(
        angle: p.spin * t,
        child: Opacity(
          opacity: opacity,
          child: SizedBox(
            width: pw,
            height: ph,
            child: ClipRect(
              child: OverflowBox(
                minWidth: _cardW,
                maxWidth: _cardW,
                minHeight: _cardH,
                maxHeight: _cardH,
                alignment: Alignment(
                  -1 + 2 * p.col / (_pieceCols - 1),
                  -1 + 2 * p.row / (_pieceRows - 1),
                ),
                child: _GlowingCard(
                  asset: widget.cardAsset,
                  accent: accent,
                  edgeGlow: 1,
                  fill: 1,
                  idlePulse: 0,
                  hollow: true,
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
// Kart: orijinal PNG + nadirlik renginde parlama katmanları.
// -----------------------------------------------------------------------------
class _GlowingCard extends StatelessWidget {
  final String asset;
  final Color accent;
  final double edgeGlow; // kenar parlaması 0..1
  final double fill; // içinin ışıkla dolması 0..1
  final double idlePulse;

  /// Parçalarda ortası boşalmış, sadece parlayan çerçeve kalsın.
  final bool hollow;

  const _GlowingCard({
    required this.asset,
    required this.accent,
    required this.edgeGlow,
    required this.fill,
    required this.idlePulse,
    this.hollow = false,
  });

  /// Görseli açan (parlatan) renk matrisi.
  static const List<double> _brighten = [
    1.6, 0, 0, 0, 60, //
    0, 1.6, 0, 0, 60, //
    0, 0, 1.6, 0, 60, //
    0, 0, 0, 1, 0, //
  ];

  @override
  Widget build(BuildContext context) {
    final light = Color.lerp(accent, Colors.white, 0.5)!;
    final card = Image.asset(
      asset,
      width: _cardW,
      height: _cardH,
      fit: BoxFit.fill,
      filterQuality: FilterQuality.high,
    );
    final haloOpacity = (0.25 + 0.15 * idlePulse + 0.75 * edgeGlow).clamp(
      0.0,
      1.0,
    );
    if (hollow) {
      // Parçalar: yalnızca çerçeve bandı kalır, içi boşalmıştır.
      final ring = ClipPath(
        clipper: const _FrameRingClipper(),
        child: ColorFiltered(
          colorFilter: ColorFilter.mode(light, BlendMode.modulate),
          child: ColorFiltered(
            colorFilter: const ColorFilter.matrix(_brighten),
            child: card,
          ),
        ),
      );
      return SizedBox(
        width: _cardW,
        height: _cardH,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: ImageFiltered(
                imageFilter: ui.ImageFilter.blur(
                  sigmaX: 6,
                  sigmaY: 6,
                  tileMode: TileMode.decal,
                ),
                child: ring,
              ),
            ),
            ring,
          ],
        ),
      );
    }
    return SizedBox(
      width: _cardW,
      height: _cardH,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Kart şeklinde dış parlama
          Positioned.fill(
            child: Opacity(
              opacity: haloOpacity,
              child: ImageFiltered(
                imageFilter: ui.ImageFilter.blur(
                  sigmaX: 8 + 14 * edgeGlow,
                  sigmaY: 8 + 14 * edgeGlow,
                  tileMode: TileMode.decal,
                ),
                child: ColorFiltered(
                  colorFilter: ColorFilter.mode(light, BlendMode.srcIn),
                  child: card,
                ),
              ),
            ),
          ),
          if (!hollow) card,
          // Isınma: kartın kendisi renkle aydınlanır (görsel aynen altta kalır)
          if (edgeGlow > 0 || hollow)
            Positioned.fill(
              child: Opacity(
                opacity: hollow ? 1 : (0.35 * edgeGlow).clamp(0.0, 1.0),
                child: ColorFiltered(
                  colorFilter: ColorFilter.mode(
                    hollow ? light : accent,
                    BlendMode.modulate,
                  ),
                  child: ColorFiltered(
                    colorFilter: const ColorFilter.matrix(_brighten),
                    child: card,
                  ),
                ),
              ),
            ),
          // İçin ışıkla dolması
          if (fill > 0 && !hollow)
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.all(_cardW * 0.06),
                child: Opacity(
                  opacity: fill.clamp(0.0, 1.0),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6),
                      gradient: RadialGradient(
                        radius: 0.85,
                        colors: [
                          Colors.white,
                          light.withValues(alpha: 0.92),
                          accent.withValues(alpha: 0.55),
                        ],
                        stops: const [0.0, 0.5, 1.0],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Kartın yalnızca dış çerçeve bandını bırakan kırpma.
class _FrameRingClipper extends CustomClipper<Path> {
  const _FrameRingClipper();

  @override
  Path getClip(Size size) {
    final band = size.width * 0.085;
    return Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addRect(
        Rect.fromLTWH(
          band,
          band,
          size.width - band * 2,
          size.height - band * 2,
        ),
      );
  }

  @override
  bool shouldReclip(covariant _FrameRingClipper oldClipper) => false;
}

/// GIF'teki gibi kartın arkasından yukarı-aşağı uzanan ışık sütunu.
class _BeamPainter extends CustomPainter {
  final Color color;
  final double intensity;

  _BeamPainter({required this.color, required this.intensity});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final light = Color.lerp(color, Colors.white, 0.6)!;
    final a = intensity.clamp(0.0, 1.0);
    final vertical = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        light.withValues(alpha: 0),
        light.withValues(alpha: 0.75 * a),
        Colors.white.withValues(alpha: 0.9 * a),
        light.withValues(alpha: 0.75 * a),
        light.withValues(alpha: 0),
      ],
      stops: const [0.0, 0.3, 0.5, 0.7, 1.0],
    ).createShader(rect);
    final c = size.center(Offset.zero);
    canvas.drawRect(
      Rect.fromCenter(center: c, width: size.width * 0.18, height: size.height),
      Paint()
        ..shader = vertical
        ..blendMode = BlendMode.plus
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
    canvas.drawRect(
      Rect.fromCenter(center: c, width: 3, height: size.height * 0.85),
      Paint()
        ..shader = vertical
        ..blendMode = BlendMode.plus
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5),
    );
  }

  @override
  bool shouldRepaint(covariant _BeamPainter old) =>
      old.intensity != intensity || old.color != color;
}

/// Yumuşak, dairesel ışık.
class _SoftGlow extends StatelessWidget {
  final Color color;
  final double size;
  final double opacity;

  const _SoftGlow({
    required this.color,
    required this.size,
    required this.opacity,
  });

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color.withValues(alpha: opacity),
              color.withValues(alpha: opacity * 0.45),
              color.withValues(alpha: 0),
            ],
            stops: const [0.0, 0.4, 1.0],
          ),
        ),
      ),
    );
  }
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

/// Merkezden yayılan yumuşak ışık hüzmeleri.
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
    final light = Color.lerp(color, Colors.white, 0.5)!;

    final shader = RadialGradient(
      colors: [
        light.withValues(alpha: a),
        color.withValues(alpha: 0.6 * a),
        color.withValues(alpha: 0),
      ],
      stops: const [0.0, 0.4, 1.0],
    ).createShader(Rect.fromCircle(center: c, radius: maxR));

    const count = 40;
    for (var i = 0; i < count; i++) {
      final ang = rotation + i * 2 * pi / count + (i.isOdd ? 0.03 : 0);
      final len = maxR * (0.55 + 0.45 * ((i * 37) % 11) / 10);
      final half = 0.018 + 0.035 * ((i * 53) % 7) / 6;
      canvas.drawPath(
        Path()
          ..moveTo(c.dx, c.dy)
          ..lineTo(c.dx + cos(ang - half) * len, c.dy + sin(ang - half) * len)
          ..lineTo(c.dx + cos(ang + half) * len, c.dy + sin(ang + half) * len)
          ..close(),
        Paint()
          ..shader = shader
          ..blendMode = BlendMode.plus
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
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

/// Kartın etrafında eğik yörüngede dönen, uzun kuyruklu enerji halkası.
/// [front] true ise yörüngenin öndeki yarısı, false ise arkadaki yarısı çizilir.
class _RingPainter extends CustomPainter {
  final Color color;
  final double angle;
  final double opacity;
  final bool front;

  _RingPainter({
    required this.color,
    required this.angle,
    required this.opacity,
    required this.front,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(-0.22);
    final rx = size.width / 2;
    final ry = size.width * 0.15;
    final light = Color.lerp(color, Colors.white, 0.6)!;

    // İki parlak baş, her birinin arkasında uzun kuyruk.
    for (var k = 0; k < 2; k++) {
      final head = angle + k * pi;
      const segs = 22;
      const tailLen = 2.2; // radyan
      for (var i = 0; i < segs; i++) {
        final a0 = head - tailLen * i / segs;
        final a1 = head - tailLen * (i + 1) / segs;
        final mid = (a0 + a1) / 2;
        // sin > 0 → yörüngenin alt/ön yarısı
        final isFront = sin(mid) > 0;
        if (isFront != front) continue;
        final f = 1 - i / segs;
        canvas.drawLine(
          Offset(cos(a0) * rx, sin(a0) * ry),
          Offset(cos(a1) * rx, sin(a1) * ry),
          Paint()
            ..strokeWidth = 1.5 + 8 * f
            ..strokeCap = StrokeCap.round
            ..color = Color.lerp(
              color,
              light,
              f,
            )!.withValues(alpha: (opacity * f).clamp(0.0, 1.0))
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, 2 + 3 * f),
        );
        if (f > 0.55) {
          canvas.drawLine(
            Offset(cos(a0) * rx, sin(a0) * ry),
            Offset(cos(a1) * rx, sin(a1) * ry),
            Paint()
              ..strokeWidth = 2.2 * f
              ..strokeCap = StrokeCap.round
              ..color = Colors.white.withValues(
                alpha: (opacity * f).clamp(0.0, 1.0),
              ),
          );
        }
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.angle != angle ||
      old.opacity != opacity ||
      old.color != color ||
      old.front != front;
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
        c + dir * max(0.0, d - 14),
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
