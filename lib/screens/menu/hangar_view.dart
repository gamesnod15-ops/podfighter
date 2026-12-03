import 'dart:math' as math;

import 'package:flutter/material.dart';

/// One upgrade row of the hangar stats panel.
class HangarStat {
  final String label;
  final String levelText;
  final int level;
  final int maxLevel;
  final Color color;
  final String iconAsset;
  final String? costLabel; // null → max level
  final VoidCallback onTap;

  const HangarStat({
    required this.label,
    required this.levelText,
    required this.level,
    required this.maxLevel,
    required this.color,
    required this.iconAsset,
    required this.costLabel,
    required this.onTap,
  });
}

/// The main menu "Hangar" screen, laid out after the design mock-up
/// (941 x 1672 design units, scaled to the device).
class HangarView extends StatefulWidget {
  final String backgroundAsset;
  final String playerName;
  final int playerLevel;
  final double levelProgress;
  final String? avatarAsset; // null → default astronaut avatar
  final int coins;
  final int lives;
  final int maxLives;
  final String livesCountdown;
  final String podName;
  final String podDescription;
  final String? podAsset; // null → default warship with animated flames
  final List<HangarStat> stats;
  final bool canCyclePods;
  final bool shieldAvailable;
  final bool questsBadge;
  final bool rewardsBadge;
  final Key? startButtonKey;

  final VoidCallback onProfile;
  final VoidCallback onFleet;
  final VoidCallback onPrevPod;
  final VoidCallback onNextPod;
  final VoidCallback onCoinPlus;
  final VoidCallback onLivesPlus;
  final VoidCallback onStart;
  final VoidCallback onShield;
  final VoidCallback onQuests;
  final VoidCallback onRewards;
  final VoidCallback onSettings;
  final VoidCallback onShop;

  const HangarView({
    super.key,
    required this.backgroundAsset,
    required this.playerName,
    required this.playerLevel,
    required this.levelProgress,
    required this.avatarAsset,
    required this.coins,
    required this.lives,
    required this.maxLives,
    required this.livesCountdown,
    required this.podName,
    required this.podDescription,
    required this.podAsset,
    required this.stats,
    required this.canCyclePods,
    required this.shieldAvailable,
    required this.questsBadge,
    required this.rewardsBadge,
    required this.onProfile,
    required this.onFleet,
    required this.onPrevPod,
    required this.onNextPod,
    required this.onCoinPlus,
    required this.onLivesPlus,
    required this.onStart,
    required this.onShield,
    required this.onQuests,
    required this.onRewards,
    required this.onSettings,
    required this.onShop,
    this.startButtonKey,
  });

  @override
  State<HangarView> createState() => _HangarViewState();
}

const String _a = 'assets/images/hangar/';
const double _designW = 941;
const double _topH = 270; // avatar, currencies, tabs
const double _midH = 1200; // ship stage … start button
const double _navH = 205; // bottom navigation

class _HangarViewState extends State<HangarView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 60),
    )..repeat();
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  /// Seconds since the controller started (wraps every 60 s).
  double get _t => _anim.value * 60;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final w = mq.size.width;
    final h = mq.size.height - mq.padding.top - mq.padding.bottom;
    final s = math.min(w / _designW, h / (_topH + _midH + _navH));

    Widget design(double height, Widget child) => SizedBox(
      width: _designW * s,
      height: height * s,
      child: FittedBox(
        fit: BoxFit.fill,
        child: SizedBox(width: _designW, height: height, child: child),
      ),
    );

    return Stack(
      children: [
        Positioned.fill(child: _background()),
        Positioned.fill(
          child: SafeArea(
            child: Column(
              children: [
                design(_topH, _buildTop()),
                Expanded(
                  child: Center(child: design(_midH, _buildMiddle())),
                ),
                design(_navH, _buildNav()),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ───────────────────────────── Background ─────────────────────────────

  Widget _background() {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(widget.backgroundAsset, fit: BoxFit.cover),
        const ColoredBox(color: Color(0x66020612)),
        CustomPaint(painter: _PlanetPainter()),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0x99030814),
                Color(0x00030814),
                Color(0x00030814),
                Color(0xCC030814),
              ],
              stops: [0.0, 0.18, 0.6, 1.0],
            ),
          ),
        ),
      ],
    );
  }

  // ───────────────────────────── Top bar ────────────────────────────────

  Widget _buildTop() {
    const nameStyle = TextStyle(
      color: Colors.white,
      fontSize: 27,
      fontWeight: FontWeight.w700,
      shadows: [Shadow(color: Colors.black54, blurRadius: 6)],
    );
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Avatar
        Positioned(
          left: 44,
          top: 18,
          width: 128,
          height: 128,
          child: GestureDetector(
            onTap: widget.onProfile,
            child: widget.avatarAsset == null
                ? Image.asset('${_a}avatar.png', fit: BoxFit.contain)
                : _customAvatar(widget.avatarAsset!),
          ),
        ),
        // Name, level, XP bar
        Positioned(
          left: 188,
          top: 30,
          width: 290,
          child: GestureDetector(
            onTap: widget.onProfile,
            behavior: HitTestBehavior.opaque,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.playerName,
                  style: nameStyle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  'Seviye ${widget.playerLevel}',
                  style: const TextStyle(
                    color: Color(0xFFA9C4E8),
                    fontSize: 21,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 10),
                _xpBar(widget.levelProgress),
              ],
            ),
          ),
        ),
        // Coins
        Positioned(
          left: 492,
          top: 32,
          width: 205,
          height: 57,
          child: _pill(
            asset: '${_a}pill_gold.png',
            textLeft: 0.27,
            textRight: 0.73,
            plusFrom: 0.72,
            text: _compact(widget.coins),
            textColor: const Color(0xFFFFE08A),
            onPlus: widget.onCoinPlus,
          ),
        ),
        // Lives
        Positioned(
          left: 712,
          top: 34,
          width: 205,
          height: 53,
          child: _pill(
            asset: '${_a}pill_plain.png',
            textLeft: 0.25,
            textRight: 0.74,
            plusFrom: 0.73,
            text: widget.lives >= widget.maxLives
                ? '${widget.lives}'
                : '${widget.lives}  ${widget.livesCountdown}',
            textColor: Colors.white,
            onPlus: widget.onLivesPlus,
            leading: const Positioned(
              left: 14,
              top: 0,
              bottom: 0,
              child: Icon(
                Icons.favorite_rounded,
                color: Color(0xFFFF4D6D),
                size: 30,
                shadows: [Shadow(color: Color(0xAAFF2D55), blurRadius: 10)],
              ),
            ),
          ),
        ),
        // Tabs
        _tab(left: 112, asset: 'tab_profile.png', onTap: widget.onProfile),
        _tab(left: 382, asset: 'tab_fleet.png', onTap: widget.onFleet),
        _tab(left: 648, asset: 'tab_hangar.png', onTap: null, active: true),
      ],
    );
  }

  Widget _customAvatar(String asset) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const RadialGradient(
          colors: [Color(0xFF15345E), Color(0xFF071427)],
        ),
        border: Border.all(color: const Color(0xFF39B8FF), width: 4),
        boxShadow: const [BoxShadow(color: Color(0x6639B8FF), blurRadius: 14)],
      ),
      padding: const EdgeInsets.all(16),
      child: Image.asset(asset, fit: BoxFit.contain),
    );
  }

  Widget _xpBar(double v) {
    return SizedBox(
      width: 245,
      height: 14,
      child: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFF0B1A30),
              borderRadius: BorderRadius.circular(7),
              border: Border.all(color: const Color(0xFF24456E), width: 1.5),
            ),
          ),
          FractionallySizedBox(
            widthFactor: v.clamp(0.04, 1.0),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(7),
                gradient: const LinearGradient(
                  colors: [Color(0xFF1F8BFF), Color(0xFF4FE3FF)],
                ),
                boxShadow: const [
                  BoxShadow(color: Color(0x884FC3FF), blurRadius: 8),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _pill({
    required String asset,
    required double textLeft,
    required double textRight,
    required double plusFrom,
    required String text,
    required Color textColor,
    required VoidCallback onPlus,
    Widget? leading,
  }) {
    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth;
        return Stack(
          children: [
            Positioned.fill(child: Image.asset(asset, fit: BoxFit.fill)),
            ?leading,
            Positioned(
              left: w * textLeft,
              width: w * (textRight - textLeft),
              top: 0,
              bottom: 0,
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    text,
                    style: TextStyle(
                      color: textColor,
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: w * plusFrom,
              right: 0,
              top: 0,
              bottom: 0,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onPlus,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _tab({
    required double left,
    required String asset,
    required VoidCallback? onTap,
    bool active = false,
  }) {
    return Positioned(
      left: left,
      top: active ? 146 : 150,
      width: active ? 186 : 176,
      height: active ? 112 : 104,
      child: GestureDetector(
        onTap: onTap,
        child: Image.asset('$_a$asset', fit: BoxFit.contain),
      ),
    );
  }

  // ───────────────────────────── Middle ────────────────────────────────

  Widget _buildMiddle() {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Platform glow + platform
        Positioned(
          left: 470 - 290,
          top: 400,
          width: 580,
          height: 186,
          child: Image.asset('${_a}platform.png', fit: BoxFit.contain),
        ),
        AnimatedBuilder(
          animation: _anim,
          builder: (context, _) {
            final pulse = 0.55 + 0.45 * math.sin(_t * 2.4);
            return Positioned(
              left: 470 - 200,
              top: 408,
              width: 400,
              height: 120,
              child: IgnorePointer(
                child: Opacity(
                  opacity: pulse.clamp(0.0, 1.0),
                  child: Image.asset(
                    '${_a}ring_bright.png',
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            );
          },
        ),
        // Ship (bobbing) with animated flames
        AnimatedBuilder(
          animation: _anim,
          builder: (context, _) {
            final bob = math.sin(_t * 1.6) * 14;
            return Positioned(
              left: 470 - 210,
              top: -10 + bob,
              width: 420,
              height: 420,
              child: widget.podAsset == null
                  ? _defaultShip()
                  : Padding(
                      padding: const EdgeInsets.all(40),
                      child: Image.asset(
                        widget.podAsset!,
                        fit: BoxFit.contain,
                        gaplessPlayback: true,
                      ),
                    ),
            );
          },
        ),
        // Pod arrows
        if (widget.canCyclePods) ...[
          Positioned(
            left: 74,
            top: 170,
            width: 64,
            height: 68,
            child: GestureDetector(
              onTap: widget.onPrevPod,
              child: Image.asset('${_a}arrow_left.png'),
            ),
          ),
          Positioned(
            left: 803,
            top: 170,
            width: 64,
            height: 68,
            child: GestureDetector(
              onTap: widget.onNextPod,
              child: Image.asset('${_a}arrow_right.png'),
            ),
          ),
        ],
        // Name plate
        Positioned(
          left: 0,
          right: 0,
          top: 590,
          height: 84,
          child: _namePlate(),
        ),
        // Description
        Positioned(
          left: 150,
          right: 150,
          top: 684,
          child: Text(
            widget.podDescription,
            textAlign: TextAlign.center,
            maxLines: 3,
            style: const TextStyle(
              color: Color(0xFFC9D6EA),
              fontSize: 21,
              height: 1.35,
            ),
          ),
        ),
        // Stats panel
        Positioned(
          left: 52,
          width: 837,
          top: 770,
          height: 330,
          child: _statsPanel(),
        ),
        // Shield
        Positioned(
          left: 60,
          top: 1118,
          width: 110,
          height: 110,
          child: _shieldButton(),
        ),
        // Start
        Positioned(
          left: 470 - 280,
          top: 1106,
          width: 560,
          height: 134,
          child: GestureDetector(
            key: widget.startButtonKey,
            behavior: HitTestBehavior.opaque,
            onTap: widget.onStart,
            child: AnimatedBuilder(
              animation: _anim,
              builder: (context, child) => Transform.scale(
                scale: 1.0 + 0.025 * math.sin(_t * 3.2),
                child: child,
              ),
              child: Image.asset('${_a}button_gold.png', fit: BoxFit.contain),
            ),
          ),
        ),
      ],
    );
  }

  /// Default warship: flame-less sprite + three animated engine flames.
  Widget _defaultShip() {
    const shipW = 420.0;
    const shipH = shipW * 336 / 460; // ship.png aspect (1060x774 source)
    const top = (420 - shipH) / 2 - 30;
    final t = _t;
    // Nozzle exits as fractions of the sprite (left, centre, right).
    const nozzles = [
      (fx: 0.371, fy: 0.935, w: 0.094, main: false, ph: 0.0),
      (fx: 0.500, fy: 0.981, w: 0.106, main: true, ph: 1.7),
      (fx: 0.631, fy: 0.935, w: 0.094, main: false, ph: 3.1),
    ];
    final flames = <Widget>[];
    for (final n in nozzles) {
      final flick =
          1.0 +
          0.10 * math.sin(t * 31 + n.ph) +
          0.06 * math.sin(t * 53 + n.ph * 2) +
          0.05 * math.sin(t * 7.3 + n.ph);
      final fw = shipW * n.w * 1.9;
      final fh = fw * 125 / 78 * (n.main ? 1.55 : 1.3) * flick;
      flames.add(
        Positioned(
          left: shipW * n.fx - fw / 2,
          top: top + shipH * n.fy - fw * 0.28,
          width: fw,
          height: fh,
          child: Opacity(
            opacity: (0.85 + 0.15 * math.sin(t * 43 + n.ph)).clamp(0.0, 1.0),
            child: Image.asset(
              '${_a}flame_center.png',
              fit: BoxFit.fill,
              gaplessPlayback: true,
            ),
          ),
        ),
      );
    }
    return Stack(
      clipBehavior: Clip.none,
      children: [
        ...flames,
        Positioned(
          left: 0,
          top: top,
          width: shipW,
          height: shipH,
          child: Image.asset('${_a}ship.png', fit: BoxFit.contain),
        ),
      ],
    );
  }

  Widget _namePlate() {
    return Stack(
      alignment: Alignment.center,
      children: [
        // side lines
        Positioned(
          left: 96,
          right: 96,
          top: 40,
          height: 3,
          child: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Color(0x0039B8FF),
                  Color(0xCC39B8FF),
                  Color(0xCC39B8FF),
                  Color(0x0039B8FF),
                ],
                stops: [0.0, 0.3, 0.7, 1.0],
              ),
            ),
          ),
        ),
        SizedBox(
          width: 390,
          height: 84,
          child: Stack(
            children: [
              Positioned.fill(
                child: Image.asset('${_a}title_plate.png', fit: BoxFit.fill),
              ),
              Positioned(
                left: 34,
                top: 26,
                width: 22,
                height: 30,
                child: Image.asset('${_a}arrow_small_left.png'),
              ),
              Positioned(
                right: 34,
                top: 26,
                width: 22,
                height: 30,
                child: Image.asset('${_a}arrow_small_right.png'),
              ),
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 64),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      widget.podName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 36,
                        fontWeight: FontWeight.w700,
                        shadows: [
                          Shadow(color: Color(0xAA39B8FF), blurRadius: 10),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _statsPanel() {
    return Stack(
      children: [
        Positioned.fill(
          child: Image.asset(
            '${_a}empty_panel.png',
            fit: BoxFit.fill,
            centerSlice: const Rect.fromLTRB(60, 40, 240, 116),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(30, 22, 30, 22),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [for (final st in widget.stats) _statRow(st)],
          ),
        ),
      ],
    );
  }

  Widget _statRow(HangarStat st) {
    final segments = 10;
    final filled = st.maxLevel <= 0
        ? 0
        : (st.level / st.maxLevel * segments).round().clamp(0, segments);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: st.onTap,
      child: SizedBox(
        height: 70,
        child: Row(
          children: [
            SizedBox(
              width: 96,
              height: 70,
              child: Image.asset(st.iconAsset, fit: BoxFit.contain),
            ),
            const SizedBox(width: 22),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        st.label,
                        style: TextStyle(
                          color: st.color,
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 22),
                      Text(
                        st.levelText,
                        style: const TextStyle(
                          color: Color(0xFFB9C7DC),
                          fontSize: 21,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      for (int i = 0; i < segments; i++)
                        Expanded(
                          child: Container(
                            height: 10,
                            margin: EdgeInsets.only(
                              right: i == segments - 1 ? 0 : 5,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(5),
                              color: i < filled
                                  ? st.color
                                  : const Color(0xFF1E2D44),
                              boxShadow: i < filled
                                  ? [
                                      BoxShadow(
                                        color: st.color.withValues(alpha: 0.55),
                                        blurRadius: 6,
                                      ),
                                    ]
                                  : null,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 56),
            _pricePill(st.costLabel),
          ],
        ),
      ),
    );
  }

  Widget _pricePill(String? cost) {
    return Container(
      width: 144,
      height: 54,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF26354B), Color(0xFF111B2A)],
        ),
        border: Border.all(color: const Color(0xFF3B4D66), width: 2),
        boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 6)],
      ),
      child: cost == null
          ? const Center(
              child: Text(
                'MAX',
                style: TextStyle(
                  color: Color(0xFF69F0AE),
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
            )
          : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset('${_a}coin.png', width: 32, height: 32),
                const SizedBox(width: 10),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      cost,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _shieldButton() {
    final on = widget.shieldAvailable;
    return GestureDetector(
      onTap: widget.onShield,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 92,
            height: 92,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: on
                    ? const [Color(0xFF1B6FD1), Color(0xFF0A2346)]
                    : const [Color(0xFF3A2430), Color(0xFF160B12)],
              ),
              border: Border.all(
                color: on ? const Color(0xFF4FC3FF) : const Color(0xFF7A3A4A),
                width: 3,
              ),
              boxShadow: [
                BoxShadow(
                  color: on ? const Color(0x884FC3FF) : const Color(0x44000000),
                  blurRadius: 14,
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Image.asset(
                'assets/images/icons/shield.png',
                color: on ? Colors.white : Colors.white38,
              ),
            ),
          ),
          if (!on)
            Positioned(
              bottom: -14,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF6A0DAD), Color(0xFF00BFFF)],
                  ),
                ),
                child: const Text(
                  'İzle',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ───────────────────────────── Bottom nav ─────────────────────────────

  Widget _buildNav() {
    const navW = 900.0;
    const navH = navW * 180 / 776;
    const left = (_designW - navW) / 2;
    Widget zone(int i, VoidCallback onTap) => Positioned(
      left: left + navW * (0.09 + i * 0.205),
      width: navW * 0.205,
      top: 10,
      height: navH - 20,
      child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap),
    );
    Widget badge(double fx) => Positioned(
      left: left + navW * fx - 13,
      top: navH * (52 / 180) - 13 + (_navH - navH) / 2,
      width: 26,
      height: 26,
      child: Container(
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: Color(0xFFFF2B2B),
          boxShadow: [BoxShadow(color: Color(0xAAFF2B2B), blurRadius: 8)],
        ),
        alignment: Alignment.center,
        child: const Text(
          '!',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
    return Stack(
      children: [
        Positioned(
          left: left,
          top: (_navH - navH) / 2,
          width: navW,
          height: navH,
          child: Image.asset('${_a}navigation.png', fit: BoxFit.fill),
        ),
        zone(0, widget.onQuests),
        zone(1, widget.onRewards),
        zone(2, widget.onSettings),
        zone(3, widget.onShop),
        if (widget.questsBadge) badge(183 / 776),
        if (widget.rewardsBadge) badge(0.455),
      ],
    );
  }

  static String _compact(int v) {
    if (v >= 1000000) return '${(v / 1000000).toStringAsFixed(1)}M';
    if (v >= 10000) return '${(v / 1000).toStringAsFixed(1)}K';
    return '$v';
  }
}

/// Large blue planet rising from the right edge, as in the mock-up.
class _PlanetPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width * 1.32, size.height * 0.42);
    final r = size.width * 0.78;
    final rect = Rect.fromCircle(center: c, radius: r);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.55, -0.35),
          radius: 1.0,
          colors: const [
            Color(0xFF2A6FB8),
            Color(0xFF123C73),
            Color(0xFF071A36),
            Color(0xFF040C1C),
          ],
          stops: const [0.0, 0.35, 0.7, 1.0],
        ).createShader(rect),
    );
    // atmosphere rim
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * 0.012
        ..color = const Color(0xFF5FC8FF)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, size.width * 0.012),
    );
    canvas.drawCircle(
      c,
      r + size.width * 0.03,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * 0.05
        ..color = const Color(0x332F8BFF)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, size.width * 0.04),
    );
  }

  @override
  bool shouldRepaint(covariant _PlanetPainter oldDelegate) => false;
}
