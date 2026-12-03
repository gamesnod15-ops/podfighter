import 'package:intl/intl.dart';
import 'package:flutter/material.dart';
import 'package:pod_fighter/screens/quests/quests_screen.dart';
import 'package:pod_fighter/models/sector_model.dart';
import 'package:pod_fighter/services/storage_service.dart';

typedef SystemsChanged = void Function(dynamic coinSystem, dynamic goalSystem);

/// Asset root for the quests panel (Gorevler_PNG_Assets).
const String kQuestUi = 'assets/images/quests';

/// Formats a whole number Turkish style (10.246), as in the panel design.
String formatThousands(BuildContext context, num value) =>
    NumberFormat.decimalPattern('tr').format(value.floor());

/// A stretchable PNG frame (9-slice). [scale] shrinks the frame's corners:
/// the image is laid out [scale] times larger and then fitted back down, so
/// the glowing borders stay crisp and thin on any card size.
class QuestFrame extends StatelessWidget {
  final String asset;
  final Rect slice;
  final double scale;
  final EdgeInsetsGeometry padding;
  final Widget? child;
  final double? width;
  final double? height;
  const QuestFrame({
    super.key,
    required this.asset,
    required this.slice,
    required this.scale,
    this.padding = EdgeInsets.zero,
    this.child,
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
                    '$kQuestUi/$asset',
                    centerSlice: slice,
                    fit: BoxFit.fill,
                    filterQuality: FilterQuality.medium,
                  ),
                ),
              ),
            ),
          ),
          Padding(padding: padding, child: child ?? const SizedBox.shrink()),
        ],
      ),
    );
  }
}

/// Glowing PNG progress bar: dark track with a cyan fill.
class QuestProgressBar extends StatelessWidget {
  final double value;
  final double height;
  const QuestProgressBar({super.key, required this.value, this.height = 9});

  @override
  Widget build(BuildContext context) {
    final v = value.clamp(0.0, 1.0);
    return SizedBox(
      height: height,
      child: LayoutBuilder(
        builder: (context, c) {
          final fillW = c.maxWidth * v;
          return Stack(
            children: [
              Positioned.fill(
                child: QuestFrame(
                  asset: 'bar_track.png',
                  slice: const Rect.fromLTRB(16, 14, 311, 18),
                  scale: 32 / height,
                ),
              ),
              if (v > 0)
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: fillW < height ? height : fillW,
                  child: QuestFrame(
                    asset: 'bar_fill_cyan.png',
                    slice: const Rect.fromLTRB(10, 8, 310, 12),
                    scale: 20 / height,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class HolographicTabDialog extends StatefulWidget {
  final dynamic coinSystem;
  final dynamic goalSystem;
  final int currentReach;
  final SystemsChanged? onSystemsChanged;
  final double kumulatifKm;
  final List<int> tamamlananlar;
  const HolographicTabDialog({
    super.key,
    this.coinSystem,
    this.goalSystem,
    this.currentReach = 0,
    this.onSystemsChanged,
    this.kumulatifKm = 0.0,
    this.tamamlananlar = const [],
  });
  @override
  State<HolographicTabDialog> createState() => _HolographicTabDialogState();
}

class _HolographicTabDialogState extends State<HolographicTabDialog> {
  late dynamic coinSystem;
  late dynamic goalSystem;

  @override
  void initState() {
    super.initState();
    coinSystem = widget.coinSystem;
    goalSystem = widget.goalSystem;
  }

  Future<void> _onQuestRewardClaimed() async {
    final freshCoins = await StorageService.getSpaceCoins();
    if (!mounted) return;
    setState(() {
      coinSystem.totalCoins = freshCoins;
    });
    if (widget.onSystemsChanged != null) {
      widget.onSystemsChanged!(coinSystem, goalSystem);
    }
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final panelW = (screen.width - 24).clamp(280.0, 440.0);
    final panelH = (panelW * 1.38).clamp(0.0, screen.height - 64);
    const cut = 18.0;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 24),
      child: SizedBox(
        width: panelW,
        height: panelH,
        child: CustomPaint(
          foregroundPainter: const _PanelGlowPainter(cut: cut),
          child: ClipPath(
            clipper: const _ChamferClipper(cut: cut),
            child: Stack(
              children: [
                Positioned.fill(
                  child: Image.asset(
                    '$kQuestUi/panel_bg.png',
                    fit: BoxFit.fill,
                  ),
                ),
                // Soft blue light from the top and a hint of violet below,
                // like the reference panel.
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          const Color(0xFF1C5C8E).withValues(alpha: 0.35),
                          Colors.transparent,
                          const Color(0xFF2A1F5C).withValues(alpha: 0.25),
                        ],
                        stops: const [0.0, 0.45, 1.0],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 16, 14, 12),
                  child: Column(
                    children: [
                      _Header(
                        coins: coinSystem != null
                            ? (coinSystem.totalCoins as num)
                            : null,
                      ),
                      const SizedBox(height: 16),
                      _JourneyPanel(
                        kumulatifKm: widget.kumulatifKm,
                        tamamlananlar: widget.tamamlananlar,
                      ),
                      Expanded(
                        child: QuestsScreen(
                          currentReach: widget.currentReach,
                          onRewardClaimed: _onQuestRewardClaimed,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Header: balance pill with "+" and the close button ────────────────────
class _Header extends StatelessWidget {
  final num? coins;
  const _Header({required this.coins});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: Row(
        children: [
          QuestFrame(
            asset: 'balance_pill.png',
            slice: const Rect.fromLTRB(40, 36, 280, 40),
            scale: 2.0,
            height: 40,
            padding: const EdgeInsets.only(left: 6, right: 2),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset('$kQuestUi/ic_coin.png', width: 30, height: 30),
                const SizedBox(width: 8),
                Text(
                  coins != null ? formatThousands(context, coins!) : '-',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 21,
                    height: 1.0,
                    shadows: [Shadow(color: Color(0xAA4FC3FF), blurRadius: 8)],
                  ),
                ),
                const SizedBox(width: 8),
                Image.asset('$kQuestUi/ic_plus.png', width: 38, height: 34),
              ],
            ),
          ),
          const Spacer(),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => Navigator.of(context).pop(),
            child: Image.asset('$kQuestUi/ic_close.png', width: 40, height: 38),
          ),
        ],
      ),
    );
  }
}

// ── Panel shape: chamfered corners with a neon glow ───────────────────────
Path _chamferPath(Size s, double c) => Path()
  ..moveTo(c, 0)
  ..lineTo(s.width - c, 0)
  ..lineTo(s.width, c)
  ..lineTo(s.width, s.height - c)
  ..lineTo(s.width - c, s.height)
  ..lineTo(c, s.height)
  ..lineTo(0, s.height - c)
  ..lineTo(0, c)
  ..close();

class _ChamferClipper extends CustomClipper<Path> {
  final double cut;
  const _ChamferClipper({required this.cut});
  @override
  Path getClip(Size size) => _chamferPath(size, cut);
  @override
  bool shouldReclip(_ChamferClipper old) => old.cut != cut;
}

class _PanelGlowPainter extends CustomPainter {
  final double cut;
  const _PanelGlowPainter({required this.cut});

  @override
  void paint(Canvas canvas, Size size) {
    final p = _chamferPath(size, cut);
    canvas.drawPath(
      p,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..color = const Color(0xFF1EA7FF).withValues(alpha: 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
    canvas.drawPath(
      p,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..color = const Color(0xFF39C6FF)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );
    canvas.drawPath(
      p,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = const Color(0xFFCFF4FF),
    );
  }

  @override
  bool shouldRepaint(_PanelGlowPainter old) => old.cut != cut;
}

// ── Galactic journey card ─────────────────────────────────────────────────
class _JourneyPanel extends StatelessWidget {
  final double kumulatifKm;
  final List<int> tamamlananlar;
  const _JourneyPanel({required this.kumulatifKm, required this.tamamlananlar});

  @override
  Widget build(BuildContext context) {
    final allDone = tamamlananlar.length >= allSectors.length;
    if (allDone) return const SizedBox.shrink();

    final activeSectorIndex = getActiveSectorIndex(kumulatifKm);
    final sector = allSectors[activeSectorIndex];
    final isCompleted = tamamlananlar.contains(activeSectorIndex);
    final progress = isCompleted
        ? 1.0
        : getSectorProgress(kumulatifKm, activeSectorIndex);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GestureDetector(
        onTap: () => Navigator.pushNamed(context, '/sector_journey'),
        child: SizedBox(
          height: 104,
          child: Stack(
            children: [
              Positioned.fill(
                child: QuestFrame(
                  asset: 'card_galaxy.png',
                  slice: const Rect.fromLTRB(44, 44, 643, 68),
                  scale: 2.6,
                ),
              ),
              // Planet glow tucked into the bottom-right corner.
              Positioned(
                right: 4,
                bottom: 4,
                child: ClipRRect(
                  borderRadius: const BorderRadius.only(
                    bottomRight: Radius.circular(12),
                  ),
                  child: Image.asset(
                    '$kQuestUi/planet_corner.png',
                    height: 50,
                    fit: BoxFit.fitHeight,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
                child: Row(
                  children: [
                    Image.asset(
                      '$kQuestUi/ic_galaxy.png',
                      width: 46,
                      height: 46,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'GALAKTİK YOLCULUK',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Color(0xFFA9D6EC),
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 2.2,
                                  ),
                                ),
                              ),
                              Text(
                                'Aşama ${activeSectorIndex + 1} / ${allSectors.length}',
                                style: const TextStyle(
                                  color: Color(0xFFC9DDF0),
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            sector.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 6),
                          FractionallySizedBox(
                            widthFactor: 0.82,
                            child: QuestProgressBar(value: progress, height: 8),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            '${formatThousands(context, kumulatifKm)} / ${formatThousands(context, sector.targetKm)} km',
                            style: const TextStyle(
                              color: Color(0xFFC9DDF0),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 4),
                    Image.asset(
                      '$kQuestUi/ic_arrow.png',
                      width: 32,
                      height: 29,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
