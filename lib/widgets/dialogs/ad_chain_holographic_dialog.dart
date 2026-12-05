import 'package:flutter/material.dart';

const String kAdChainUi = 'assets/images/ad-chain';

class AdChainStepData {
  final int stepNumber;
  final String title;
  final String rewardText;
  final IconData icon;
  final Color accentColor;
  final bool isCompleted;
  final bool isCurrent;

  const AdChainStepData({
    required this.stepNumber,
    required this.title,
    required this.rewardText,
    required this.icon,
    required this.accentColor,
    required this.isCompleted,
    required this.isCurrent,
  });

  bool get isLocked => !isCompleted && !isCurrent;
}

const Color _kCyan = Color(0xFF3FE3FF);
const Color _kMuted = Color(0xFFB7C3D3);
const Color _kDone = Color(0xFF5BF0A5);

const double _kCardWidth = 150;
const double _kCardHeight = 282;
const double _kCardGap = 12;

/// Turns the menu's plain reward strings into the Turkish copy of the mock-up.
String _displayReward(String raw) => raw
    .replaceAll('coin', 'Coin')
    .replaceAll('karti', 'kartı')
    .replaceAll('ozel', 'özel');

/// 9-slice frame: lays the image out [scale]× bigger and shrinks it back, so
/// the corners keep their drawn proportions at small sizes.
class _AdFrame extends StatelessWidget {
  final String asset;
  final Rect slice;
  final double scale;
  final EdgeInsetsGeometry padding;
  final Widget child;
  final double? width;
  final double? height;

  const _AdFrame({
    required this.asset,
    required this.slice,
    required this.scale,
    required this.child,
    this.padding = EdgeInsets.zero,
    this.width,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          Positioned.fill(
            child: LayoutBuilder(
              builder: (context, c) => FittedBox(
                fit: BoxFit.fill,
                child: SizedBox(
                  width: c.maxWidth * scale,
                  height: c.maxHeight * scale,
                  child: Image.asset(
                    '$kAdChainUi/$asset',
                    centerSlice: slice,
                    fit: BoxFit.fill,
                    filterQuality: FilterQuality.medium,
                  ),
                ),
              ),
            ),
          ),
          Padding(padding: padding, child: child),
        ],
      ),
    );
  }
}

class AdChainHolographicDialog extends StatefulWidget {
  final List<AdChainStepData> steps;
  final int remainingAds;
  final bool isLoading;
  final VoidCallback onClose;
  final ValueChanged<int> onWatchStep;

  const AdChainHolographicDialog({
    super.key,
    required this.steps,
    required this.remainingAds,
    required this.isLoading,
    required this.onClose,
    required this.onWatchStep,
  });

  @override
  State<AdChainHolographicDialog> createState() =>
      _AdChainHolographicDialogState();
}

class _AdChainHolographicDialogState extends State<AdChainHolographicDialog> {
  final ScrollController _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    // Bring the active step into view when the chain is already underway.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      final index = widget.steps.indexWhere((s) => s.isCurrent);
      if (index <= 0) return;
      final target = (index * (_kCardWidth + _kCardGap)).clamp(
        0.0,
        _scroll.position.maxScrollExtent,
      );
      _scroll.jumpTo(target);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasRights = widget.remainingAds > 0;
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: _AdFrame(
          asset: 'panel_bg.png',
          slice: const Rect.fromLTRB(70, 130, 294, 380),
          scale: 1.0,
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Header(
                remainingAds: widget.remainingAds,
                onClose: widget.isLoading ? null : widget.onClose,
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  'Her adım farklı ödül verir. Son adım ekstra skin kartı ve coin açıyor.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 14,
                    height: 1.35,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: _kCardHeight,
                child: ListView.separated(
                  controller: _scroll,
                  scrollDirection: Axis.horizontal,
                  padding: EdgeInsets.zero,
                  itemCount: widget.steps.length,
                  separatorBuilder: (_, _) => const SizedBox(width: _kCardGap),
                  itemBuilder: (_, i) => _StepCard(
                    step: widget.steps[i],
                    isLoading: widget.isLoading,
                    onWatchStep: widget.onWatchStep,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _TipBox(hasRights: hasRights),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final int remainingAds;
  final VoidCallback? onClose;

  const _Header({required this.remainingAds, required this.onClose});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Image.asset('$kAdChainUi/ic_rocket.png', width: 58, height: 54),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Reklam Zinciri',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.2,
                  shadows: [Shadow(color: Color(0x8000B8FF), blurRadius: 10)],
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Günlük hak: $remainingAds / 5',
                style: const TextStyle(
                  color: _kCyan,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        GestureDetector(
          onTap: onClose,
          behavior: HitTestBehavior.opaque,
          child: Opacity(
            opacity: onClose == null ? 0.5 : 1,
            child: Image.asset(
              '$kAdChainUi/btn_close.png',
              width: 50,
              height: 40,
              fit: BoxFit.fill,
            ),
          ),
        ),
      ],
    );
  }
}

class _StepCard extends StatelessWidget {
  final AdChainStepData step;
  final bool isLoading;
  final ValueChanged<int> onWatchStep;

  const _StepCard({
    required this.step,
    required this.isLoading,
    required this.onWatchStep,
  });

  @override
  Widget build(BuildContext context) {
    final current = step.isCurrent;
    final done = step.isCompleted;

    final Widget cornerIcon = done
        ? const Icon(Icons.check_circle, color: _kDone, size: 26)
        : Image.asset(
            '$kAdChainUi/${current ? 'ic_coin.png' : 'ic_crate.png'}',
            width: 28,
            height: 28,
          );

    final Widget chest = Opacity(
      opacity: done ? 0.45 : 1,
      child: Image.asset(
        '$kAdChainUi/${current || done ? 'chest_active.png' : 'chest_locked.png'}',
        width: 104,
        height: 80,
        fit: BoxFit.contain,
      ),
    );

    return _AdFrame(
      asset: current ? 'card_active.png' : 'card_locked.png',
      slice: current
          ? const Rect.fromLTRB(40, 50, 186, 228)
          : const Rect.fromLTRB(40, 50, 169, 228),
      scale: 1.35,
      width: _kCardWidth,
      height: _kCardHeight,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
      child: Column(
        children: [
          Row(
            children: [
              _NumberTag(number: step.stepNumber, active: current),
              const Spacer(),
              cornerIcon,
            ],
          ),
          chest,
          const SizedBox(height: 4),
          Text(
            step.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: current ? Colors.white : const Color(0xFFE3E9F1),
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 2),
          SizedBox(
            height: 34,
            child: Text(
              _displayReward(step.rewardText),
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: current ? _kCyan : _kMuted,
                fontSize: 13.5,
                height: 1.2,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const Spacer(),
          _StatusChip(step: step),
          const SizedBox(height: 10),
          _ActionButton(
            step: step,
            isLoading: isLoading,
            onTap: current && !isLoading
                ? () => onWatchStep(step.stepNumber)
                : null,
          ),
        ],
      ),
    );
  }
}

/// Slanted step-number badge from the mock-up, drawn in code so it works for
/// every step number.
class _NumberTag extends StatelessWidget {
  final int number;
  final bool active;

  const _NumberTag({required this.number, required this.active});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _TagPainter(active: active),
      child: SizedBox(
        width: 46,
        height: 30,
        child: Center(
          child: Text(
            '$number',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 19,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ),
    );
  }
}

class _TagPainter extends CustomPainter {
  final bool active;

  _TagPainter({required this.active});

  @override
  void paint(Canvas canvas, Size size) {
    const slant = 9.0;
    final path = Path()
      ..moveTo(slant, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width - slant, size.height)
      ..lineTo(0, size.height)
      ..close();
    final colors = active
        ? const [Color(0xFF2A9FCB), Color(0xFF0D4E73)]
        : const [Color(0xFF6B7584), Color(0xFF3A424E)];
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colors,
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = (active ? _kCyan : Colors.white).withValues(alpha: 0.45),
    );
  }

  @override
  bool shouldRepaint(_TagPainter old) => old.active != active;
}

class _StatusChip extends StatelessWidget {
  final AdChainStepData step;

  const _StatusChip({required this.step});

  @override
  Widget build(BuildContext context) {
    final current = step.isCurrent;
    final label = step.isCompleted
        ? 'Tamam'
        : current
        ? 'Aktif'
        : 'Kilitli';
    final color = step.isCompleted
        ? _kDone
        : current
        ? _kCyan
        : const Color(0xFFD6DDE6);

    return SizedBox(
      width: 76,
      height: 30,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: Image.asset(
              '$kAdChainUi/${current ? 'chip_active.png' : 'chip_locked.png'}',
              fit: BoxFit.fill,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final AdChainStepData step;
  final bool isLoading;
  final VoidCallback? onTap;

  const _ActionButton({
    required this.step,
    required this.isLoading,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final current = step.isCurrent;

    Widget content;
    if (current && isLoading) {
      content = const SizedBox(
        width: 18,
        height: 18,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
        ),
      );
    } else {
      final Widget icon = current
          ? Image.asset('$kAdChainUi/ic_play.png', width: 16, height: 17)
          : step.isCompleted
          ? const Icon(Icons.check_rounded, color: _kDone, size: 18)
          : Image.asset('$kAdChainUi/ic_lock.png', width: 14, height: 16);
      final label = current
          ? 'Reklam İzle'
          : step.isCompleted
          ? 'Tamamlandı'
          : 'Kilitli';
      content = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          icon,
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: current ? Colors.white : const Color(0xFFD6DDE6),
                fontSize: 14,
                fontWeight: FontWeight.w900,
                shadows: current
                    ? const [Shadow(color: Color(0x80003A66), blurRadius: 4)]
                    : null,
              ),
            ),
          ),
        ],
      );
    }

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: double.infinity,
        height: 38,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: Image.asset(
                '$kAdChainUi/${current ? 'btn_watch.png' : 'btn_locked.png'}',
                fit: BoxFit.fill,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: content,
            ),
          ],
        ),
      ),
    );
  }
}

class _TipBox extends StatelessWidget {
  final bool hasRights;

  const _TipBox({required this.hasRights});

  @override
  Widget build(BuildContext context) {
    return _AdFrame(
      asset: 'tip_bg.png',
      slice: const Rect.fromLTRB(30, 25, 319, 63),
      scale: 1.0,
      padding: const EdgeInsets.fromLTRB(18, 14, 16, 14),
      child: Row(
        children: [
          SizedBox(
            width: 26,
            child: hasRights
                ? Image.asset('$kAdChainUi/ic_bolt.png', width: 22, height: 34)
                : const Icon(Icons.schedule, color: Colors.white54, size: 24),
          ),
          const SizedBox(width: 14),
          Container(
            width: 1.2,
            height: 34,
            color: Colors.white.withValues(alpha: 0.25),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              hasRights
                  ? 'Sıradaki aktif düğmeye basarak zinciri devam ettirebilirsin.'
                  : 'Bugünlük tüm reklam zinciri tamamlandı. Zincir yarın sıfırlanır.',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.9),
                fontSize: 13,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
