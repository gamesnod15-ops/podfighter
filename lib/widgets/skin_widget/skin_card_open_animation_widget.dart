import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

class SkinCardOpenAnimationWidget extends StatefulWidget {
  final String cardAsset;
  final String skinAsset;
  final String skinName;
  final bool autoPlay;
  final VoidCallback? onAnimationEnd;

  const SkinCardOpenAnimationWidget({
    super.key,
    required this.cardAsset,
    required this.skinAsset,
    required this.skinName,
    this.autoPlay = false,
    this.onAnimationEnd,
  });

  @override
  State<SkinCardOpenAnimationWidget> createState() =>
      _SkinCardOpenAnimationWidgetState();
}

class _ShardData {
  final int row;
  final int col;
  final Offset flyDir;
  final double rotateDelta;

  _ShardData(this.row, this.col, this.flyDir, this.rotateDelta);
}

enum _AnimPhase { intro, idle, shaking, opening, revealed, dismissing }

class _SkinCardOpenAnimationWidgetState
    extends State<SkinCardOpenAnimationWidget>
    with TickerProviderStateMixin {
  late AnimationController _introController;
  late Animation<double> _introScale;

  late AnimationController _idleController;
  late AnimationController _shakeController;
  late AnimationController _openController;
  late AnimationController _dismissController;

  late Animation<double> _dismissOpacity;
  late Animation<double> _dismissScale;
  late Animation<double> _cardFadeOut;
  late Animation<double> _shatterT;
  late Animation<double> _skinScale;
  late Animation<double> _skinOpacity;

  late List<_ShardData> _shards;

  _AnimPhase _phase = _AnimPhase.intro;

  static const double _cardW = 180.0;
  static const double _cardH = 270.0;
  static const int _cols = 3;
  static const int _rows = 4;
  static const Duration _autoOpenDelay = Duration(milliseconds: 650);
  static const Duration _autoDismissDelay = Duration(milliseconds: 900);

  @override
  void initState() {
    super.initState();
    _shards = _buildShards();

    _introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _introScale = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _introController, curve: Curves.elasticOut),
    );
    _introController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        if (mounted) {
          setState(() => _phase = _AnimPhase.idle);
        }
        _idleController.repeat();
        if (widget.autoPlay) {
          _scheduleAutoAction(
            _autoOpenDelay,
            expectedPhase: _AnimPhase.idle,
            action: _startOpening,
          );
        }
      }
    });

    _idleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 6000),
    );

    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
    _shakeController.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() => _phase = _AnimPhase.opening);
        _openController.forward(from: 0);
      }
    });

    _openController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    );
    _cardFadeOut = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _openController,
        curve: const Interval(0.0, 0.14, curve: Curves.easeIn),
      ),
    );
    _shatterT = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _openController,
        curve: const Interval(0.10, 0.60, curve: Curves.easeOut),
      ),
    );
    _skinScale = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _openController,
        curve: const Interval(0.55, 1.0, curve: Curves.elasticOut),
      ),
    );
    _skinOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _openController,
        curve: const Interval(0.55, 0.70, curve: Curves.easeIn),
      ),
    );
    _openController.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() => _phase = _AnimPhase.revealed);
        _idleController.repeat();
        if (widget.autoPlay) {
          _scheduleAutoAction(
            _autoDismissDelay,
            expectedPhase: _AnimPhase.revealed,
            action: _startDismiss,
          );
        }
      }
    });

    _dismissController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _dismissOpacity = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _dismissController, curve: Curves.easeIn),
    );
    _dismissScale = Tween<double>(begin: 1.0, end: 0.3).animate(
      CurvedAnimation(parent: _dismissController, curve: Curves.easeIn),
    );
    _dismissController.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        widget.onAnimationEnd?.call();
      }
    });

    _introController.forward();
  }

  void _onCardTap() {
    if (_phase == _AnimPhase.revealed) {
      _startDismiss();
      return;
    }
    if (_phase == _AnimPhase.dismissing) return;
    if (_phase != _AnimPhase.idle) return;
    _startOpening();
  }

  void _startOpening() {
    if (!mounted || _phase != _AnimPhase.idle) return;
    setState(() => _phase = _AnimPhase.shaking);
    _idleController.stop();
    _shakeController.forward(from: 0);
  }

  void _startDismiss() {
    if (!mounted || _phase != _AnimPhase.revealed) return;
    setState(() => _phase = _AnimPhase.dismissing);
    _idleController.stop();
    _dismissController.forward(from: 0);
  }

  void _scheduleAutoAction(
    Duration delay, {
    required _AnimPhase expectedPhase,
    required VoidCallback action,
  }) {
    unawaited(
      Future<void>.delayed(delay, () {
        if (!mounted || _phase != expectedPhase) return;
        action();
      }),
    );
  }

  List<_ShardData> _buildShards() {
    final rng = Random();
    final shards = <_ShardData>[];
    for (int r = 0; r < _rows; r++) {
      for (int c = 0; c < _cols; c++) {
        final dx = c - (_cols - 1) / 2.0;
        final dy = r - (_rows - 1) / 2.0;
        final len = sqrt(dx * dx + dy * dy);
        final dir = len == 0
            ? Offset(rng.nextDouble() - 0.5, rng.nextDouble() - 0.5)
            : Offset(dx / len, dy / len);
        final rot = (rng.nextDouble() - 0.5) * 2.5 * pi;
        shards.add(_ShardData(r, c, dir, rot));
      }
    }
    return shards;
  }

  @override
  void dispose() {
    _introController.dispose();
    _idleController.dispose();
    _shakeController.dispose();
    _openController.dispose();
    _dismissController.dispose();
    super.dispose();
  }

  Widget _buildShard(_ShardData shard) {
    final shardW = _cardW / _cols;
    final shardH = _cardH / _rows;

    return AnimatedBuilder(
      animation: _shatterT,
      builder: (context, child) {
        final t = _shatterT.value;
        final tx = shard.flyDir.dx * t * 320;
        final ty = shard.flyDir.dy * t * 320;
        final rot = shard.rotateDelta * t;
        final opacity = (1.0 - t * 1.1).clamp(0.0, 1.0);

        if (opacity <= 0) return const SizedBox.shrink();

        return Transform.translate(
          offset: Offset(tx, ty),
          child: Transform.rotate(
            angle: rot,
            child: Opacity(
              opacity: opacity,
              child: SizedBox(
                width: shardW,
                height: shardH,
                child: ClipRect(
                  child: Transform.translate(
                    offset: Offset(-shard.col * shardW, -shard.row * shardH),
                    child: Image.asset(
                      widget.cardAsset,
                      width: _cardW,
                      height: _cardH,
                      fit: BoxFit.fill,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCardBody() {
    final tilt = Matrix4.identity()
      ..setEntry(3, 2, 0.0018)
      ..rotateY(-0.20)
      ..rotateX(0.10);
    return Transform(
      transform: tilt,
      alignment: Alignment.center,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: Colors.cyanAccent.withValues(alpha: 0.35),
              blurRadius: 24,
              spreadRadius: 6,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.asset(
            widget.cardAsset,
            width: _cardW,
            height: _cardH,
            fit: BoxFit.fill,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shardW = _cardW / _cols;
    final shardH = _cardH / _rows;

    return GestureDetector(
      onTap: widget.autoPlay ? null : _onCardTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedBuilder(
        animation: Listenable.merge([
          _introController,
          _idleController,
          _shakeController,
          _openController,
          _dismissController,
        ]),
        builder: (context, _) {
          final idleV = _idleController.value;
          final rotAngle = idleV * 2 * pi;
          final bobOffset = sin(idleV * 2 * pi) * 8.0;
          final shakeOffset = (_phase == _AnimPhase.shaking)
              ? sin(_shakeController.value * 2 * pi * 7) * 14.0
              : 0.0;

          final bool skinVisible =
              (_phase == _AnimPhase.opening && _skinOpacity.value > 0) ||
              _phase == _AnimPhase.revealed ||
              _phase == _AnimPhase.dismissing;
          final bool shattering =
              _phase == _AnimPhase.opening && _openController.value < 0.55;

          final double beamOpacity;
          if (_phase == _AnimPhase.opening && shattering) {
            beamOpacity = (1.0 - _openController.value / 0.18).clamp(0.0, 1.0);
          } else if (_phase == _AnimPhase.dismissing) {
            beamOpacity = _dismissOpacity.value;
          } else if (skinVisible) {
            beamOpacity = _skinOpacity.value;
          } else if (_phase == _AnimPhase.intro || _phase == _AnimPhase.idle) {
            beamOpacity = 1.0;
          } else {
            beamOpacity = 0.0;
          }

          return Stack(
            alignment: Alignment.center,
            children: [
              if (beamOpacity > 0)
                Opacity(
                  opacity: beamOpacity,
                  child: Transform.rotate(
                    angle: rotAngle,
                    child: Image.asset(
                      'assets/images/effects/light-beam.png',
                      width: 340,
                      height: 340,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              if (_phase == _AnimPhase.intro)
                Transform.scale(
                  scale: _introScale.value,
                  child: _buildCardBody(),
                ),
              if (_phase == _AnimPhase.idle)
                Transform.translate(
                  offset: Offset(0, bobOffset),
                  child: _buildCardBody(),
                ),
              if (_phase == _AnimPhase.shaking)
                Transform.translate(
                  offset: Offset(0, shakeOffset),
                  child: _buildCardBody(),
                ),
              if (_phase == _AnimPhase.opening && _cardFadeOut.value > 0)
                Opacity(opacity: _cardFadeOut.value, child: _buildCardBody()),
              if (_phase == _AnimPhase.opening && _shatterT.value > 0)
                SizedBox(
                  width: _cardW,
                  height: _cardH,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: _shards.map((s) {
                      return Positioned(
                        left: s.col * shardW,
                        top: s.row * shardH,
                        child: _buildShard(s),
                      );
                    }).toList(),
                  ),
                ),
              if (skinVisible)
                Opacity(
                  opacity: _phase == _AnimPhase.dismissing
                      ? _dismissOpacity.value
                      : _phase == _AnimPhase.revealed
                      ? 1.0
                      : _skinOpacity.value,
                  child: Transform.scale(
                    scale: _phase == _AnimPhase.dismissing
                        ? _dismissScale.value
                        : _phase == _AnimPhase.revealed
                        ? 1.0
                        : _skinScale.value,
                    child: Image.asset(
                      widget.skinAsset,
                      width: 150,
                      height: 150,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              if (_phase == _AnimPhase.idle)
                Transform.translate(
                  offset: Offset(0, 190 + bobOffset * 0.4),
                  child: _buildOpenCardLabel(idleV),
                ),
              if (_phase == _AnimPhase.revealed)
                Transform.translate(
                  offset: const Offset(0, 120),
                  child: _buildTakeSkinButton(),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildOpenCardLabel(double idleV) {
    final pulse = sin(idleV * 4 * pi) * 0.5 + 0.5;
    return Transform(
      alignment: Alignment.center,
      transform: Matrix4.skewX(-0.18),
      child: ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (bounds) => const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFFFD700),
            Color(0xFFFFFFFF),
            Color(0xFFFFAA00),
            Color(0xFFFFD700),
          ],
          stops: [0.0, 0.35, 0.65, 1.0],
        ).createShader(bounds),
        child: Text(
          'KARTI AÇ',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w900,
            letterSpacing: 8,
            color: Colors.white,
            shadows: [
              Shadow(
                color: const Color(0xFFFFD700).withValues(
                  alpha: 0.5 + pulse * 0.5,
                ),
                blurRadius: 12 + pulse * 16,
              ),
              Shadow(
                color: Colors.orangeAccent.withValues(alpha: 0.7),
                blurRadius: 6,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTakeSkinButton() {
    return GestureDetector(
      onTap: widget.autoPlay ? null : _onCardTap,
      child: Transform(
        alignment: Alignment.center,
        transform: Matrix4.skewX(-0.18),
        child: ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (bounds) => const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF00FFC2), Color(0xFFFFFFFF), Color(0xFF00BFFF)],
            stops: [0.0, 0.5, 1.0],
          ).createShader(bounds),
          child: const Text(
            'SKİNİ AL',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w900,
              letterSpacing: 6,
              color: Colors.white,
              shadows: [
                Shadow(color: Colors.cyanAccent, blurRadius: 20),
                Shadow(color: Colors.white, blurRadius: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
