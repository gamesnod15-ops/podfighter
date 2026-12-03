import 'package:intl/intl.dart';
import 'package:pod_fighter/screens/settings/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:pod_fighter/screens/quests/quests_screen.dart';
import 'package:pod_fighter/screens/profile/hint_screen.dart';
import 'package:pod_fighter/models/quest_definitions.dart';
import 'package:pod_fighter/models/sector_model.dart';
import 'package:pod_fighter/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

class _HolographicTabDialogState extends State<HolographicTabDialog>
    with SingleTickerProviderStateMixin {
  late dynamic coinSystem;
  late dynamic goalSystem;
  late final TabController _tabs;
  bool _hasCompletedQuest = false;

  @override
  void initState() {
    super.initState();
    coinSystem = widget.coinSystem;
    goalSystem = widget.goalSystem;
    _tabs = TabController(length: 3, vsync: this);
    _checkQuestRedDot();
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _checkQuestRedDot() async {
    final prefs = await SharedPreferences.getInstance();
    final currentGoalKm = await StorageService.getCurrentGoalKm();
    final Map<String, dynamic> map = {};
    for (final quest in allQuests) {
      if (quest.id.startsWith('reach_')) {
        map['${quest.id}_reached'] = prefs.getInt('${quest.id}_reached') ?? 0;
      } else {
        map['${quest.id}_collected'] =
            prefs.getInt('${quest.id}_collected') ?? 0;
      }
      map['${quest.id}_claimed'] =
          prefs.getBool('${quest.id}_claimed') ?? false;
    }
    final hasCompleted = allQuests.any(
      (q) =>
          q.isVisible(map, currentGoalKm) &&
          q.isCompleted(map) &&
          !q.isClaimed(map),
    );
    if (!mounted) return;
    setState(() => _hasCompletedQuest = hasCompleted);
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
    _checkQuestRedDot();
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final panelW = (screen.width - 24).clamp(280.0, 440.0);
    final panelH = (panelW * 1.47).clamp(0.0, screen.height - 64);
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
                      const SizedBox(height: 12),
                      _TabStrip(
                        controller: _tabs,
                        showDot: _hasCompletedQuest,
                        labels: const ['Görevler', 'İpuçları', 'Ayarlar'],
                      ),
                      const SizedBox(height: 14),
                      Expanded(
                        child: TabBarView(
                          controller: _tabs,
                          children: [
                            Column(
                              children: [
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
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: HintScreen(),
                            ),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                width: double.infinity,
                                height: double.infinity,
                                decoration: const BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      Color(0xFF0F0C29),
                                      Color(0xFF302B63),
                                      Color(0xFF24243e),
                                    ],
                                  ),
                                ),
                                child: SettingsScreen(),
                              ),
                            ),
                          ],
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

// ── Tabs: Görevler / İpuçları / Ayarlar ────────────────────────────────────
class _TabStrip extends StatelessWidget {
  final TabController controller;
  final bool showDot;
  final List<String> labels;
  const _TabStrip({
    required this.controller,
    required this.showDot,
    required this.labels,
  });

  static const _icons = [
    Icons.assignment_outlined,
    Icons.lightbulb_outline_rounded,
    Icons.settings_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: AnimatedBuilder(
        animation: controller.animation!,
        builder: (context, _) {
          final pos = controller.animation!.value;
          return CustomPaint(
            painter: _TabStripPainter(position: pos, count: labels.length),
            child: Row(
              children: List.generate(labels.length, (i) {
                final t = (1 - (pos - i).abs()).clamp(0.0, 1.0);
                final color = Color.lerp(
                  const Color(0xFFB9D3EC),
                  Colors.white,
                  t,
                )!;
                return Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => controller.animateTo(i),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    _icons[i],
                                    size: 22,
                                    color: Color.lerp(
                                      const Color(0xFF6EC9F2),
                                      const Color(0xFF7FE3FF),
                                      t,
                                    ),
                                    shadows: const [
                                      Shadow(
                                        color: Color(0xFF29B6F6),
                                        blurRadius: 8,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(width: 7),
                                  Text(
                                    labels[i],
                                    style: TextStyle(
                                      color: color,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                              if (i == 0 && showDot)
                                Positioned(
                                  right: -12,
                                  top: -6,
                                  child: Container(
                                    width: 10,
                                    height: 10,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFF2D2D),
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.red.withValues(
                                            alpha: 0.7,
                                          ),
                                          blurRadius: 6,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          );
        },
      ),
    );
  }
}

class _TabStripPainter extends CustomPainter {
  final double position;
  final int count;
  const _TabStripPainter({required this.position, required this.count});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width / count;
    const c = 9.0;

    // Whole strip: faint chamfered outline and dark fill.
    final strip = Path()
      ..moveTo(c, 0)
      ..lineTo(size.width - c, 0)
      ..lineTo(size.width, c)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..lineTo(0, c)
      ..close();
    canvas.drawPath(
      strip,
      Paint()..color = const Color(0xFF071A30).withValues(alpha: 0.55),
    );
    canvas.drawPath(
      strip,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0xFF2C6FA0).withValues(alpha: 0.55),
    );

    // Dividers between inactive tabs.
    final div = Paint()
      ..color = const Color(0xFF3F86B8).withValues(alpha: 0.5)
      ..strokeWidth = 1.2;
    for (int i = 1; i < count; i++) {
      final x = w * i;
      final nearActive =
          (position - i).abs() < 1.0 || (position - (i - 1)).abs() < 1.0;
      if (!nearActive) {
        canvas.drawLine(Offset(x, 12), Offset(x, size.height - 12), div);
      }
    }

    // Active tab: chamfered glowing block that slides with the page.
    final left = position * w;
    final r = Rect.fromLTWH(left, 0, w, size.height);
    final tab = Path()
      ..moveTo(r.left + c, r.top)
      ..lineTo(r.right, r.top)
      ..lineTo(r.right, r.bottom - c)
      ..lineTo(r.right - c, r.bottom)
      ..lineTo(r.left, r.bottom)
      ..lineTo(r.left, r.top + c)
      ..close();
    canvas.drawPath(
      tab,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1B5E93), Color(0xFF0D3560)],
        ).createShader(r),
    );
    canvas.drawPath(
      tab,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = const Color(0xFF2EC5FF).withValues(alpha: 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    canvas.drawPath(
      tab,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = const Color(0xFF5FD4FF),
    );

    // Bright baseline under the whole strip, strongest under the active tab.
    final base = Paint()
      ..strokeWidth = 2
      ..color = const Color(0xFF2EA8E6).withValues(alpha: 0.7);
    canvas.drawLine(
      Offset(0, size.height),
      Offset(size.width, size.height),
      base,
    );
    canvas.drawLine(
      Offset(r.left, size.height),
      Offset(r.right - c, size.height),
      Paint()
        ..strokeWidth = 3
        ..color = const Color(0xFF7FE6FF)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );
  }

  @override
  bool shouldRepaint(_TabStripPainter old) =>
      old.position != position || old.count != count;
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
