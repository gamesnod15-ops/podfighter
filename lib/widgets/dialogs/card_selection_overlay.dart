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
                        const SizedBox(height: 24),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            const spacing = 4.0;
                            final cardCount = widget.cards.length.clamp(1, 3);
                            final cardWidth =
                                (constraints.maxWidth -
                                    (spacing * (cardCount - 1))) /
                                cardCount;
                            final imageHeight = math.max(
                              100.0,
                              math.min(148.0, cardWidth * 1.22),
                            );

                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: List.generate(widget.cards.length, (i) {
                                return Expanded(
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
                                        child: _buildCard(i, imageHeight),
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
        return Column(
          children: [
            Text(
              'GUCLENME ZAMANI',
              style: TextStyle(
                color: Colors.cyanAccent,
                fontSize: 18,
                fontWeight: FontWeight.w800,
                letterSpacing: 4,
                shadows: [
                  Shadow(
                    color: Colors.cyanAccent.withValues(alpha: glow * 0.9),
                    blurRadius: 18 * glow,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Bir kart sec',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.48),
                fontSize: 12,
                letterSpacing: 2,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildCard(int index, double imageHeight) {
    final card = widget.cards[index];
    final nextLevel = (widget.runState.levelOf(card.id) + 1).clamp(1, 5);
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
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  card.name,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFF77DBFF),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                    shadows: [
                      Shadow(color: Colors.white, blurRadius: 10),
                      Shadow(color: Color(0xFF39D2FF), blurRadius: 18),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Image.asset(
                  _powerCardImage(card.id),
                  height: imageHeight,
                  fit: BoxFit.contain,
                ),
                const SizedBox(height: 10),
                Text(
                  card.levelDescriptions[nextLevel - 1],
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.78),
                    fontSize: 10,
                    height: 1.35,
                  ),
                ),
              ],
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
