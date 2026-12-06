import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

/// Açılıştaki NodGames logo ekranı.
///
/// Logo karanlıktan büyüyerek gelir, arkasında turuncu bir parıltı belirir,
/// üzerinden bir ışık geçer ve ekran kararak splash'e geçilir. Süre 3 sn.
class IntroScreen extends StatefulWidget {
  final VoidCallback? onIntroComplete;
  const IntroScreen({super.key, this.onIntroComplete});

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen>
    with TickerProviderStateMixin {
  static const _totalDuration = Duration(milliseconds: 3000);
  static const _logoAsset = 'assets/images/intro/nodgames_logo.png';
  static const _orange = Color(0xFFFF8A1E);

  late final AnimationController _controller;
  late final AnimationController _glowController;

  late final Animation<double> _fadeIn;
  late final Animation<double> _scale;
  late final Animation<double> _blur;
  late final Animation<double> _sweep;
  late final Animation<double> _fadeOut;
  late final Animation<double> _glowPulse;

  bool _finished = false;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(duration: _totalDuration, vsync: this);
    _glowController = AnimationController(
      duration: const Duration(milliseconds: 1400),
      vsync: this,
    );

    // 0.00–0.30: karanlıktan belirme ve büyüme (hafif bulanıklıktan netleşme)
    _fadeIn = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.25, curve: Curves.easeOut),
    );
    _scale = Tween<double>(begin: 0.72, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.35, curve: Curves.easeOutBack),
      ),
    );
    _blur = Tween<double>(begin: 10.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.3, curve: Curves.easeOut),
      ),
    );
    // 0.38–0.70: logonun üzerinden ışık geçişi
    _sweep = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.38, 0.70, curve: Curves.easeInOut),
    );
    // 0.88–1.00: ekran kararır
    _fadeOut = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.88, 1.0, curve: Curves.easeIn),
      ),
    );
    _glowPulse = CurvedAnimation(
      parent: _glowController,
      curve: Curves.easeInOut,
    );

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) _complete();
    });
    _controller.forward();
    _glowController.repeat(reverse: true);
  }

  void _complete() {
    if (_finished || !mounted) return;
    _finished = true;
    if (widget.onIntroComplete != null) {
      widget.onIntroComplete!();
    } else {
      Navigator.of(context).pushReplacementNamed('/story_intro');
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    precacheImage(const AssetImage(_logoAsset), context);
  }

  @override
  void dispose() {
    _controller.dispose();
    _glowController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final logoWidth = math.min(size.width * 0.82, 460.0);

    return Scaffold(
      backgroundColor: Colors.black,
      body: AnimatedBuilder(
        animation: Listenable.merge([_controller, _glowController]),
        builder: (context, _) {
          final appear = _fadeIn.value;
          final glow = appear * (0.55 + 0.45 * _glowPulse.value);

          return Opacity(
            opacity: _fadeOut.value,
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Logonun arkasındaki sıcak turuncu ışık
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      radius: 0.75,
                      colors: [
                        _orange.withValues(alpha: 0.28 * glow),
                        const Color(0xFF2A1200).withValues(alpha: 0.35 * glow),
                        Colors.black,
                      ],
                      stops: const [0.0, 0.45, 1.0],
                    ),
                  ),
                ),
                Center(
                  child: Opacity(
                    opacity: appear,
                    child: Transform.scale(
                      scale: _scale.value,
                      child: _buildLogo(logoWidth),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildLogo(double width) {
    Widget logo = Image.asset(
      _logoAsset,
      width: width,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
    );

    // Işık geçişi: sadece logonun dolu piksellerine parlak bir şerit çizer.
    final t = _sweep.value;
    if (t > 0.0 && t < 1.0) {
      final center = -0.4 + 1.8 * t;
      logo = ShaderMask(
        blendMode: BlendMode.srcATop,
        shaderCallback: (rect) => LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.transparent,
            Colors.white.withValues(alpha: 0.55),
            Colors.transparent,
          ],
          stops: [
            (center - 0.12).clamp(0.0, 1.0),
            center.clamp(0.0, 1.0),
            (center + 0.12).clamp(0.0, 1.0),
          ],
        ).createShader(rect),
        child: logo,
      );
    }

    final blur = _blur.value;
    if (blur > 0.05) {
      logo = ImageFiltered(
        imageFilter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: logo,
      );
    }
    return logo;
  }
}
