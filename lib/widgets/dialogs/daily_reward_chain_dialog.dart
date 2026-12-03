import 'dart:math' as math;

import 'package:flutter/material.dart';

/// "Günlük Ödül Zinciri" popup.
///
/// Layout is measured from the reference design (a 995 x 1310 px panel) and
/// rendered with a single scale factor [_k], so every gap, icon and font keeps
/// the reference proportions on any screen size.
class DailyRewardChainDialog extends StatelessWidget {
  /// Ads still to watch today (5 = nothing done, 0 = chain finished).
  final int remainingAds;
  final VoidCallback onClose;
  final VoidCallback onWatchNow;

  const DailyRewardChainDialog({
    super.key,
    required this.remainingAds,
    required this.onClose,
    required this.onWatchNow,
  });

  static const String _dir = 'assets/images/daily-chain';
  static const int _total = 5;

  // Reference panel size (px) the measurements below come from.
  static const double _refW = 995;
  static const double _refH = 1380;

  static const _steps = <_ChainStep>[
    _ChainStep(
      step: 5,
      title: 'Scout Cache',
      icon: '$_dir/icons_token.png',
      rewards: [_Reward('$_dir/icons_gold.png', '+150 Jeton')],
    ),
    _ChainStep(
      step: 4,
      title: 'Booster Crate',
      icon: '$_dir/icons_token.png',
      rewards: [_Reward('$_dir/icons_gold.png', '+250 Jeton')],
    ),
    _ChainStep(
      step: 3,
      title: 'Card Signal',
      icon: '$_dir/icons_skin_cards.png',
      rewards: [_Reward('$_dir/icons_skin_cards.png', '1 Skin Kartı')],
    ),
    _ChainStep(
      step: 2,
      title: 'Deep Vault',
      icon: '$_dir/icons_token.png',
      rewards: [_Reward('$_dir/icons_gold.png', '+400 Jeton')],
    ),
    _ChainStep(
      step: 1,
      title: 'Final Relay',
      icon: '$_dir/icons_skin.png',
      rewards: [
        _Reward('$_dir/icons_gold.png', '+700 Jeton +'),
        _Reward('$_dir/icons_skin.png', 'Skin'),
      ],
    ),
  ];

  int get _remaining => remainingAds.clamp(0, _total);
  int get _completed => _total - _remaining;

  _StepState _stateOf(int step) {
    if (_remaining < step) return _StepState.completed;
    if (_remaining == step) return _StepState.active;
    return _StepState.locked;
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final panelW = math.min(size.width - 24, 460.0);
    final k = math.min(panelW / _refW, (size.height * 0.9) / _refH);
    final w = _refW * k;
    final h = _refH * k;

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: EdgeInsets.zero,
      child: SizedBox(
        width: w,
        height: h,
        child: DecoratedBox(
          decoration: BoxDecoration(
            image: DecorationImage(
              image: const AssetImage('$_dir/panels_main.png'),
              // 9-slice: keep the chamfered corners, stretch the straight sides.
              centerSlice: const Rect.fromLTRB(120, 110, 323, 360),
              scale: 443 / w,
              fit: BoxFit.fill,
            ),
          ),
          child: _Content(dialog: this, k: k),
        ),
      ),
    );
  }
}

enum _StepState { completed, active, locked }

class _Reward {
  final String icon;
  final String text;
  const _Reward(this.icon, this.text);
}

class _ChainStep {
  final int step;
  final String title;
  final String icon;
  final List<_Reward> rewards;
  const _ChainStep({
    required this.step,
    required this.title,
    required this.icon,
    required this.rewards,
  });
}

class _Content extends StatelessWidget {
  final DailyRewardChainDialog dialog;
  final double k;

  const _Content({required this.dialog, required this.k});

  static const String _dir = DailyRewardChainDialog._dir;
  static const Color _cyan = Color(0xFF3FD8FF);

  double s(double px) => px * k;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: s(35)),
      child: Column(
        children: [
          SizedBox(height: s(78)),
          _header(),
          SizedBox(height: s(14)),
          _headerGlow(),
          SizedBox(height: s(14)),
          _description(),
          SizedBox(height: s(26)),
          _chain(),
          SizedBox(height: s(28)),
          for (var i = 0; i < DailyRewardChainDialog._steps.length; i++) ...[
            if (i > 0) SizedBox(height: s(15)),
            _row(DailyRewardChainDialog._steps[i]),
          ],
          const Spacer(),
          _cta(),
          SizedBox(height: s(48)),
        ],
      ),
    );
  }

  // ── Header ────────────────────────────────────────────────

  Widget _header() {
    final done = dialog._completed;
    return SizedBox(
      height: s(120),
      child: Row(
        children: [
          SizedBox(width: s(22)),
          Image.asset(
            '$_dir/icons_rocket.png',
            width: s(123),
            height: s(120),
            fit: BoxFit.contain,
          ),
          SizedBox(width: s(32)),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Günlük Ödül Zinciri',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: s(50),
                      fontWeight: FontWeight.w900,
                      height: 1.1,
                      shadows: const [
                        Shadow(color: Color(0x99000000), blurRadius: 6),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: s(12)),
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '$done / ${DailyRewardChainDialog._total}',
                        style: const TextStyle(
                          color: _cyan,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const TextSpan(text: ' görev tamamlandı'),
                    ],
                  ),
                  style: TextStyle(
                    color: const Color(0xFF7FE3FF),
                    fontSize: s(31),
                    fontWeight: FontWeight.w600,
                    height: 1.1,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: dialog.onClose,
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: EdgeInsets.all(s(6)),
              child: Image.asset(
                '$_dir/icons_close.png',
                width: s(88),
                height: s(80),
                fit: BoxFit.contain,
              ),
            ),
          ),
          SizedBox(width: s(10)),
        ],
      ),
    );
  }

  Widget _headerGlow() {
    return Padding(
      padding: EdgeInsets.only(left: s(190)),
      child: Image.asset(
        '$_dir/effects_glow_2.png',
        height: s(14),
        width: double.infinity,
        fit: BoxFit.fill,
      ),
    );
  }

  Widget _description() {
    return SizedBox(
      width: double.infinity,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Padding(
          padding: EdgeInsets.only(left: s(18)),
          child: Text(
            'Her reklamda farklı ödül kazanırsın. Son adımda mega ödül var!',
            maxLines: 1,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.92),
              fontSize: s(30),
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  // ── Progress chain ────────────────────────────────────────

  Widget _chain() {
    final done = dialog._completed;
    final total = DailyRewardChainDialog._total;
    // Node centres and chest box in panel coordinates (minus side padding).
    const firstCx = 113.0 - 35;
    const pitch = 154.0;
    const nodeD = 50.0;
    const chestL = 813.0 - 35;
    const chestW = 112.0;
    const chainH = 100.0;
    const cy = chainH / 2;

    final children = <Widget>[];

    // Connecting lines (node → node, last node → chest).
    for (var i = 0; i < total; i++) {
      final x0 = firstCx + i * pitch + nodeD / 2;
      final x1 = i < total - 1
          ? firstCx + (i + 1) * pitch - nodeD / 2
          : chestL + 6;
      final lit = i < done;
      children.add(
        Positioned(
          left: s(x0),
          width: s(x1 - x0),
          top: s(cy) - s(3),
          height: s(6),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(s(3)),
              gradient: LinearGradient(
                colors: lit
                    ? const [Color(0xFF4CF59A), Color(0xFF3FD8FF)]
                    : i < total - 1
                    ? const [Color(0xFF3C8FC4), Color(0xFF6CC6F0)]
                    : const [Color(0xFF6CC6F0), Color(0x556CC6F0)],
              ),
              boxShadow: [
                BoxShadow(
                  color: (lit ? const Color(0xFF4CF59A) : _cyan).withValues(
                    alpha: 0.35,
                  ),
                  blurRadius: s(8),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // Nodes. The ring fills 80/90 of the PNG, so draw it slightly larger.
    const pngD = nodeD * 90 / 80;
    for (var i = 0; i < total; i++) {
      final String asset;
      if (i < done) {
        asset = '$_dir/progress_node_completed.png';
      } else if (i == done) {
        asset = '$_dir/progress_node_active.png';
      } else {
        asset = '$_dir/progress_node_empty.png';
      }
      final cx = firstCx + i * pitch;
      children.add(
        Positioned(
          left: s(cx - pngD / 2),
          top: s(cy - pngD / 2),
          width: s(pngD),
          height: s(pngD),
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (i == done)
                Container(
                  width: s(nodeD),
                  height: s(nodeD),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: _cyan.withValues(alpha: 0.55),
                        blurRadius: s(16),
                      ),
                    ],
                  ),
                ),
              Image.asset(asset, fit: BoxFit.contain),
              if (i < done)
                Icon(
                  Icons.check_rounded,
                  color: const Color(0xFF4CF59A),
                  size: s(30),
                ),
            ],
          ),
        ),
      );
    }

    // Mega chest at the end of the chain.
    children.add(
      Positioned(
        left: s(chestL),
        top: 0,
        width: s(chestW),
        height: s(chainH),
        child: Image.asset('$_dir/chests_mega.png', fit: BoxFit.contain),
      ),
    );

    return SizedBox(
      height: s(chainH),
      width: double.infinity,
      child: Stack(clipBehavior: Clip.none, children: children),
    );
  }

  // ── Step rows ─────────────────────────────────────────────

  Widget _row(_ChainStep step) {
    final state = dialog._stateOf(step.step);
    final active = state == _StepState.active;
    final completed = state == _StepState.completed;

    final bg = switch (state) {
      _StepState.active => '$_dir/rows_empty_active.png',
      _StepState.completed => '$_dir/rows_empty_completed.png',
      _StepState.locked => '$_dir/rows_empty_locked.png',
    };
    final rowW = s(925);
    const rowRefH = 125.0;

    return Container(
      height: s(rowRefH),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(s(30)),
        boxShadow: active
            ? [
                BoxShadow(
                  color: _cyan.withValues(alpha: 0.45),
                  blurRadius: s(26),
                  spreadRadius: s(1),
                ),
              ]
            : null,
        image: DecorationImage(
          image: AssetImage(bg),
          centerSlice: const Rect.fromLTRB(48, 30, 612, 66),
          scale: 660 / rowW,
          fit: BoxFit.fill,
        ),
      ),
      child: Row(
        children: [
          SizedBox(width: s(46)),
          _rowBadge(step, state),
          SizedBox(width: s(28)),
          Container(
            width: s(3),
            height: s(76),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(s(2)),
              color: active
                  ? _cyan.withValues(alpha: 0.75)
                  : completed
                  ? const Color(0xFF4CF59A).withValues(alpha: 0.55)
                  : const Color(0xFF6C8DB5).withValues(alpha: 0.45),
            ),
          ),
          SizedBox(width: s(37)),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  step.title,
                  maxLines: 1,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: s(38),
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                    shadows: const [
                      Shadow(color: Color(0x88000000), blurRadius: 4),
                    ],
                  ),
                ),
                SizedBox(height: s(8)),
                _rewardLine(step),
              ],
            ),
          ),
          if (active)
            Image.asset(
              '$_dir/buttons_active.png',
              width: s(188),
              height: s(70),
              fit: BoxFit.fill,
            )
          else if (completed)
            _doneBadge(),
          SizedBox(width: s(26)),
        ],
      ),
    );
  }

  Widget _rowBadge(_ChainStep step, _StepState state) {
    final d = s(92);
    switch (state) {
      case _StepState.locked:
        return Image.asset(
          '$_dir/icons_lock.png',
          width: d,
          height: d,
          fit: BoxFit.contain,
        );
      case _StepState.completed:
        return Image.asset(
          '$_dir/icons_check.png',
          width: d,
          height: d,
          fit: BoxFit.contain,
        );
      case _StepState.active:
        return Container(
          width: d,
          height: d,
          padding: EdgeInsets.all(s(16)),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const RadialGradient(
              colors: [Color(0xFF0E4E7A), Color(0xFF07243F)],
            ),
            border: Border.all(color: _cyan, width: s(4)),
            boxShadow: [
              BoxShadow(color: _cyan.withValues(alpha: 0.5), blurRadius: s(16)),
            ],
          ),
          child: Image.asset(step.icon, fit: BoxFit.contain),
        );
    }
  }

  Widget _rewardLine(_ChainStep step) {
    final style = TextStyle(
      color: Colors.white.withValues(alpha: 0.95),
      fontSize: s(31),
      fontWeight: FontWeight.w500,
      height: 1.1,
    );
    final parts = <Widget>[];
    for (var i = 0; i < step.rewards.length; i++) {
      final r = step.rewards[i];
      if (i > 0) parts.add(SizedBox(width: s(14)));
      parts
        ..add(
          Image.asset(r.icon, width: s(38), height: s(38), fit: BoxFit.contain),
        )
        ..add(SizedBox(width: s(14)))
        ..add(Text(r.text, style: style));
    }
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Row(mainAxisSize: MainAxisSize.min, children: parts),
    );
  }

  Widget _doneBadge() {
    return Container(
      width: s(188),
      height: s(70),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        image: DecorationImage(
          image: const AssetImage('$_dir/buttons_empty_completed.png'),
          centerSlice: const Rect.fromLTRB(30, 20, 190, 45),
          scale: 220 / s(188),
          fit: BoxFit.fill,
        ),
      ),
      child: Text(
        'ALINDI',
        style: TextStyle(
          color: const Color(0xFFB8FFD6),
          fontSize: s(28),
          fontWeight: FontWeight.w900,
          letterSpacing: s(2),
        ),
      ),
    );
  }

  // ── Call to action ────────────────────────────────────────

  Widget _cta() {
    if (dialog._remaining > 0) {
      return _PressableImage(
        asset: '$_dir/buttons_watch_large_preview.png',
        width: s(780),
        height: s(780 * 88 / 403),
        onTap: dialog.onWatchNow,
      );
    }
    return Container(
      width: s(850),
      height: s(130),
      decoration: BoxDecoration(
        image: DecorationImage(
          image: const AssetImage('$_dir/rows_empty_completed.png'),
          centerSlice: const Rect.fromLTRB(48, 30, 612, 66),
          scale: 660 / s(850),
          fit: BoxFit.fill,
        ),
      ),
      padding: EdgeInsets.symmetric(horizontal: s(30)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Image.asset('$_dir/icons_check.png', width: s(56), height: s(56)),
          SizedBox(width: s(18)),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'Bugünlük tamamlandı! Yarın tekrar gel.',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: s(34),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Image button with a small press-down scale.
class _PressableImage extends StatefulWidget {
  final String asset;
  final double width;
  final double height;
  final VoidCallback onTap;

  const _PressableImage({
    required this.asset,
    required this.width,
    required this.height,
    required this.onTap,
  });

  @override
  State<_PressableImage> createState() => _PressableImageState();
}

class _PressableImageState extends State<_PressableImage> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _set(true),
      onTapCancel: () => _set(false),
      onTapUp: (_) => _set(false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? 0.95 : 1,
        duration: const Duration(milliseconds: 90),
        child: Image.asset(
          widget.asset,
          width: widget.width,
          height: widget.height,
          fit: BoxFit.fill,
        ),
      ),
    );
  }
}
