import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:pod_fighter/models/power_card_definitions.dart';

class CardSelectionOverlay extends StatefulWidget {
  final List<PowerCardDef> cards;
  final CardRunState runState;
  final void Function(CardId) onCardSelected;

  const CardSelectionOverlay({
    super.key,
    required this.cards,
    required this.runState,
    required this.onCardSelected,
  });

  @override
  State<CardSelectionOverlay> createState() => _CardSelectionOverlayState();
}

class _CardSelectionOverlayState extends State<CardSelectionOverlay>
    with TickerProviderStateMixin {
  late final AnimationController _entranceCtrl;
  late final AnimationController _glowCtrl;
  late final AnimationController _floatCtrl;
  final List<AnimationController> _cardCtrls = [];
  final List<Animation<double>> _cardFades = [];
  final List<Animation<Offset>> _cardSlides = [];
  int? _selectedIndex;

  @override
  void initState() {
    super.initState();
    _entranceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    )..forward();
    _glowCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _floatCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat();

    for (var i = 0; i < widget.cards.length; i++) {
      final ctrl = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 420),
      );
      _cardCtrls.add(ctrl);
      _cardFades.add(CurvedAnimation(parent: ctrl, curve: Curves.easeOut));
      _cardSlides.add(
        Tween<Offset>(
          begin: const Offset(0, 0.22),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: ctrl, curve: Curves.easeOutBack)),
      );
    }
    _startStaggeredEntrance();
  }

  Future<void> _startStaggeredEntrance() async {
    await Future.delayed(const Duration(milliseconds: 160));
    for (var i = 0; i < _cardCtrls.length; i++) {
      _cardCtrls[i].forward();
      if (i < _cardCtrls.length - 1) {
        await Future.delayed(const Duration(milliseconds: 120));
      }
    }
  }

  @override
  void dispose() {
    _entranceCtrl.dispose();
    _glowCtrl.dispose();
    _floatCtrl.dispose();
    for (final controller in _cardCtrls) {
      controller.dispose();
    }
    super.dispose();
  }

  void _pick(int index) async {
    if (_selectedIndex != null) return;
    setState(() => _selectedIndex = index);
    await Future.delayed(const Duration(milliseconds: 280));
    widget.onCardSelected(widget.cards[index].id);
  }

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: Container(
          color: const Color(0xFF000A18).withValues(alpha: 0.84),
          child: FadeTransition(
            opacity: CurvedAnimation(
              parent: _entranceCtrl,
              curve: Curves.easeOut,
            ),
            child: SlideTransition(
              position:
                  Tween<Offset>(
                    begin: const Offset(0, 0.04),
                    end: Offset.zero,
                  ).animate(
                    CurvedAnimation(
                      parent: _entranceCtrl,
                      curve: Curves.easeOutCubic,
                    ),
                  ),
              child: SafeArea(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 18,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildTitle(),
                        const SizedBox(height: 12),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            // Kartlar her zaman 3'lü düzene göre boyutlanır;
                            // daha az kart varsa ortalanır.
                            const spacing = 2.0;
                            final cardWidth =
                                (constraints.maxWidth - (spacing * 2)) / 3;

                            return Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: List.generate(widget.cards.length, (i) {
                                return SizedBox(
                                  width:
                                      cardWidth +
                                      (i == widget.cards.length - 1
                                          ? 0
                                          : spacing),
                                  child: Padding(
                                    padding: EdgeInsets.only(
                                      right: i == widget.cards.length - 1
                                          ? 0
                                          : spacing,
                                    ),
                                    child: SlideTransition(
                                      position: _cardSlides[i],
                                      child: FadeTransition(
                                        opacity: _cardFades[i],
                                        child: _floating(i, _buildCard(i)),
                                      ),
                                    ),
                                  ),
                                );
                              }),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTitle() {
    return AnimatedBuilder(
      animation: _glowCtrl,
      builder: (_, __) {
        final glow = 0.5 + (0.5 * _glowCtrl.value);
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(child: _titleSeparator(glow, leftSide: true)),
            const SizedBox(width: 12),
            ShaderMask(
              blendMode: BlendMode.srcIn,
              shaderCallback: (rect) => const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFE9FCFF), Color(0xFF7FE6FF)],
              ).createShader(rect),
              child: Text(
                'GÜÇLENME ZAMANI',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2.6,
                  height: 1.1,
                  shadows: [
                    Shadow(
                      color: const Color(
                        0xFF39D2FF,
                      ).withValues(alpha: 0.35 + glow * 0.35),
                      blurRadius: 10 + 8 * glow,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Flexible(child: _titleSeparator(glow, leftSide: false)),
          ],
        );
      },
    );
  }

  /// Başlığın iki yanındaki, kartlara doğru sönen ışıklı ayraç.
  Widget _titleSeparator(double glow, {required bool leftSide}) {
    const cyan = Color(0xFF6FE3FF);
    final line = Container(
      height: 1.4,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: leftSide ? Alignment.centerLeft : Alignment.centerRight,
          end: leftSide ? Alignment.centerRight : Alignment.centerLeft,
          colors: [cyan.withValues(alpha: 0), cyan.withValues(alpha: 0.85)],
        ),
        boxShadow: [
          BoxShadow(
            color: cyan.withValues(alpha: 0.25 + 0.2 * glow),
            blurRadius: 6,
          ),
        ],
      ),
    );
    final diamond = Transform.rotate(
      angle: 0.785398,
      child: Container(
        width: 5,
        height: 5,
        decoration: BoxDecoration(
          color: const Color(0xFFD8F8FF),
          boxShadow: [
            BoxShadow(
              color: cyan.withValues(alpha: 0.5 + 0.4 * glow),
              blurRadius: 6 + 4 * glow,
            ),
          ],
        ),
      ),
    );
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 72),
      child: Row(
        children: leftSide
            ? [Expanded(child: line), const SizedBox(width: 6), diamond]
            : [diamond, const SizedBox(width: 6), Expanded(child: line)],
      ),
    );
  }

  /// Kartın yavaşça yukarı aşağı süzülmesi; her kart farklı fazda.
  Widget _floating(int index, Widget child) {
    return AnimatedBuilder(
      animation: _floatCtrl,
      child: child,
      builder: (_, c) {
        final phase = index * 2 * math.pi / 3;
        final dy = math.sin(_floatCtrl.value * 2 * math.pi + phase) * 4;
        return Transform.translate(offset: Offset(0, dy), child: c);
      },
    );
  }

  Widget _buildCard(int index) {
    final card = widget.cards[index];
    final isSelected = _selectedIndex == index;
    final isDimmed = _selectedIndex != null && !isSelected;

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 180),
      opacity: isDimmed ? 0.28 : 1,
      child: AnimatedScale(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutBack,
        scale: isSelected ? 1.06 : 1,
        child: GestureDetector(
          onTap: () => _pick(index),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: AspectRatio(
              aspectRatio: 300 / 470,
              child: Image.asset(_powerCardImage(card.id), fit: BoxFit.contain),
            ),
          ),
        ),
      ),
    );
  }

  String _powerCardImage(CardId id) {
    switch (id) {
      case CardId.fuelEfficiency:
        return 'assets/images/power-carts/fuel-card.png';
      case CardId.drone:
        return 'assets/images/power-carts/drone-support-card.png';
      case CardId.doubleEarnings:
        return 'assets/images/power-carts/double-coin-card.png';
      case CardId.shieldRegen:
        return 'assets/images/power-carts/refuse-shield-card.png';
      case CardId.luckField:
        return 'assets/images/power-carts/more-item-card.png';
      case CardId.energyWave:
        return 'assets/images/power-carts/energy-explosion-card.png';
      case CardId.timeSlow:
        return 'assets/images/power-carts/time-slowed-card.png';
      case CardId.emergencyFuel:
        return 'assets/images/power-carts/fuel-recruit-card.png';
      case CardId.weaponStorm:
        return 'assets/images/power-carts/weapon-storm-card.png';
      case CardId.goldRain:
        return 'assets/images/power-carts/catch-coin-card.png';
    }
  }
}
