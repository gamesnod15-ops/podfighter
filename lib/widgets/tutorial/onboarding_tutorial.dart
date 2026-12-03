import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Adım adım ilk oyun sonrası kullanıcıyı yönlendiren tutorial overlay.
/// [step] değeri:
///   0 → hint/upgrade butonu
///   1 → upgrade sekmesi (dialog açıkken gösterilmez, sadece geçiş)
///   2 → start butonu
class OnboardingTutorialOverlay extends StatefulWidget {
  final int step;
  final GlobalKey? hintButtonKey;
  final GlobalKey? startButtonKey;
  final VoidCallback onHintButtonTap;
  final VoidCallback onStartButtonTap;
  final VoidCallback onSkip;

  const OnboardingTutorialOverlay({
    super.key,
    required this.step,
    this.hintButtonKey,
    this.startButtonKey,
    required this.onHintButtonTap,
    required this.onStartButtonTap,
    required this.onSkip,
  });

  @override
  State<OnboardingTutorialOverlay> createState() =>
      _OnboardingTutorialOverlayState();
}

class _OnboardingTutorialOverlayState extends State<OnboardingTutorialOverlay>
    with TickerProviderStateMixin {
  late AnimationController _handCtrl;
  late AnimationController _rippleCtrl;
  late Animation<double> _handAnim;

  @override
  void initState() {
    super.initState();
    _handCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..repeat(reverse: true);

    _rippleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();

    _handAnim = Tween<double>(
      begin: 0.0,
      end: 12.0,
    ).animate(CurvedAnimation(parent: _handCtrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _handCtrl.dispose();
    _rippleCtrl.dispose();
    super.dispose();
  }

  /// Widget'ın global pozisyon + boyutunu döndürür.
  Rect? _getWidgetRect(GlobalKey? key) {
    if (key?.currentContext == null) return null;
    final box = key!.currentContext!.findRenderObject() as RenderBox?;
    if (box == null) return null;
    final pos = box.localToGlobal(Offset.zero);
    return Rect.fromLTWH(pos.dx, pos.dy, box.size.width, box.size.height);
  }

  @override
  Widget build(BuildContext context) {
    final GlobalKey? targetKey = widget.step == 0
        ? widget.hintButtonKey
        : widget.step == 2
        ? widget.startButtonKey
        : null;
    final Rect? rect = _getWidgetRect(targetKey);
    final size = MediaQuery.of(context).size;

    // Hedef buton merkezi
    final Offset spotCenter = rect != null
        ? rect.center
        : widget.step == 0
        ? Offset(size.width - 48, size.height - 48)
        : Offset(size.width / 2, size.height - 100);

    final double spotRadius = rect != null
        ? math.max(rect.width, rect.height) * 0.85
        : 50.0;

    // Mesaj ve buton aksiyonu
    final String message = widget.step == 0
        ? 'Mesafe hedefini yükselt!\nDaha uzağa git. 🚀'
        : 'Hadi oyna!';

    return Stack(
      children: [
        // Karartılmış arka plan + spotlight
        Positioned.fill(
          child: AnimatedBuilder(
            animation: _rippleCtrl,
            builder: (context, _) {
              return CustomPaint(
                painter: _SpotlightPainter(
                  center: spotCenter,
                  radius: spotRadius + 8,
                  rippleProgress: _rippleCtrl.value,
                ),
              );
            },
          ),
        ),

        // Spotlight tıklanabilir alan
        Positioned(
          left: spotCenter.dx - spotRadius - 16,
          top: spotCenter.dy - spotRadius - 16,
          child: GestureDetector(
            onTap: () {
              if (widget.step == 0) {
                widget.onHintButtonTap();
              } else if (widget.step == 2) {
                widget.onStartButtonTap();
              }
            },
            child: Container(
              width: (spotRadius + 16) * 2,
              height: (spotRadius + 16) * 2,
              color: Colors.transparent,
            ),
          ),
        ),

        // Zıplayan el işareti
        AnimatedBuilder(
          animation: _handAnim,
          builder: (context, _) {
            final handOffset = _computeHandOffset(
              spotCenter,
              spotRadius,
              size,
              _handAnim.value,
            );
            return Positioned(
              left: handOffset.dx,
              top: handOffset.dy,
              child: IgnorePointer(
                child: Text(
                  '👆',
                  style: TextStyle(
                    fontSize: 36,
                    shadows: [
                      Shadow(
                        color: Colors.cyanAccent.withValues(alpha: 0.8),
                        blurRadius: 12,
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),

        // Mesaj balonu
        Positioned(
          left: _messageBubbleLeft(spotCenter, size),
          top: _messageBubbleTop(spotCenter, size, spotRadius),
          child: IgnorePointer(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 220),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [const Color(0xFF0A2840), const Color(0xFF062030)],
                ),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: Colors.cyanAccent.withValues(alpha: 0.6),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.cyanAccent.withValues(alpha: 0.2),
                    blurRadius: 16,
                  ),
                ],
              ),
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  height: 1.5,
                ),
              ),
            ),
          ),
        ),

        // Atla butonu
        Positioned(
          top: 48,
          right: 20,
          child: GestureDetector(
            onTap: widget.onSkip,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
              ),
              child: Text(
                'Atla',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.6),
                  fontSize: 12,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Offset _computeHandOffset(
    Offset center,
    double radius,
    Size screenSize,
    double bounce,
  ) {
    // El'i spot'un altına koy
    double x = center.dx - 18;
    double y = center.dy + radius * 0.6 + bounce;
    // Ekran dışına çıkmasın
    x = x.clamp(4.0, screenSize.width - 50.0);
    y = y.clamp(4.0, screenSize.height - 60.0);
    return Offset(x, y);
  }

  double _messageBubbleLeft(Offset center, Size screenSize) {
    double x = center.dx - 110;
    return x.clamp(12.0, screenSize.width - 232.0);
  }

  double _messageBubbleTop(Offset center, Size screenSize, double radius) {
    // Spotlight'ın üstüne koy; yeterli yer yoksa altına
    final above = center.dy - radius - 90;
    if (above > 60) return above;
    return center.dy + radius + 16;
  }
}

/// Karartılmış arka plan + parlayan spotlight + ripple
class _SpotlightPainter extends CustomPainter {
  final Offset center;
  final double radius;
  final double rippleProgress;

  const _SpotlightPainter({
    required this.center,
    required this.radius,
    required this.rippleProgress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Dım arkaplan
    final bgPaint = Paint()..color = Colors.black.withValues(alpha: 0.72);
    canvas.drawRect(Offset.zero & size, bgPaint);

    // Spotlight "delik" — saveLayer + clear
    canvas.saveLayer(Offset.zero & size, Paint());
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = Colors.black.withValues(alpha: 0.72),
    );

    final holePaint = Paint()
      ..blendMode = BlendMode.clear
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
    canvas.drawCircle(center, radius, holePaint);
    canvas.restore();

    // Ripple halkalar
    for (int i = 0; i < 3; i++) {
      final t = (rippleProgress + i * 0.33) % 1.0;
      final rippleR = radius + t * 40;
      final rippleOpacity = (1.0 - t) * 0.25;
      final ripplePaint = Paint()
        ..color = Colors.cyanAccent.withValues(alpha: rippleOpacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0;
      canvas.drawCircle(center, rippleR, ripplePaint);
    }

    // Spotlight kenar parlaması
    final glowPaint = Paint()
      ..color = Colors.cyanAccent.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    canvas.drawCircle(center, radius, glowPaint);
  }

  @override
  bool shouldRepaint(_SpotlightPainter old) =>
      old.center != center ||
      old.radius != radius ||
      old.rippleProgress != rippleProgress;
}
