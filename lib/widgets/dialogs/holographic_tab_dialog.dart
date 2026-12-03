import 'package:pod_fighter/l10n/app_localizations.dart';
import 'package:pod_fighter/screens/settings/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:pod_fighter/screens/quests/quests_screen.dart';
import 'package:pod_fighter/screens/profile/hint_screen.dart';
import 'package:pod_fighter/models/quest_definitions.dart';
import 'package:pod_fighter/models/sector_model.dart';
import 'package:pod_fighter/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

typedef SystemsChanged = void Function(dynamic coinSystem, dynamic goalSystem);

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
  bool _hasCompletedQuest = false;

  @override
  void initState() {
    super.initState();
    coinSystem = widget.coinSystem;
    goalSystem = widget.goalSystem;
    _checkQuestRedDot();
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

  String _formatCoins(double coins) {
    if (coins % 1 == 0) return coins.toInt().toString();
    return coins.toStringAsFixed(1);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(24),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Colors.cyanAccent.withValues(alpha: 0.45),
              Colors.blue.withValues(alpha: 0.38),
              Colors.purple.withValues(alpha: 0.32),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(24),
          ),
          border: Border.all(
            color: Colors.cyanAccent.withValues(alpha: 0.5),
            width: 2.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.cyanAccent.withValues(alpha: 0.18),
              blurRadius: 24,
              spreadRadius: 2,
            ),
          ],
        ),
        child: DefaultTabController(
          length: 3,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 16, left: 16, right: 8),
                child: Row(
                  children: [
                    Image.asset(
                      'assets/images/coin.png',
                      width: 20,
                      height: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      coinSystem != null
                          ? _formatCoins(coinSystem.totalCoins as double)
                          : '-',
                      style: const TextStyle(
                        color: Colors.cyanAccent,
                        fontWeight: FontWeight.bold,
                        fontSize: 22,
                        fontFamily: 'Orbitron',
                        shadows: [
                          Shadow(color: Colors.cyanAccent, blurRadius: 8),
                        ],
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white70),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
              TabBar(
                labelColor: Colors.cyanAccent,
                unselectedLabelColor: Colors.white70,
                indicatorColor: Colors.cyanAccent,
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                tabs: [
                  Tab(
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Text(AppLocalizations.of(context)!.quest_title_menu),
                        if (_hasCompletedQuest)
                          Positioned(
                            right: -10,
                            top: -4,
                            child: Container(
                              width: 10,
                              height: 10,
                              decoration: const BoxDecoration(
                                color: Colors.red,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Tab(text: AppLocalizations.of(context)!.hints_title),
                  Tab(text: AppLocalizations.of(context)!.settings),
                ],
              ),
              SizedBox(
                height: 490,
                child: TabBarView(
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
                    HintScreen(),
                    Container(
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

    return GestureDetector(
      onTap: () => Navigator.pushNamed(context, '/sector_journey'),
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.fromLTRB(8, 8, 8, 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.60),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: Colors.cyanAccent.withValues(alpha: 0.5),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.cyanAccent.withValues(alpha: 0.15),
              blurRadius: 14,
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(
              Icons.travel_explore,
              color: Colors.cyanAccent.withValues(alpha: 0.9),
              size: 28,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'GALAKTİK YOLCULUK',
                        style: TextStyle(
                          color: Colors.cyanAccent.withValues(alpha: 0.85),
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.5,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        'Sektör ${activeSectorIndex + 1} / ${allSectors.length}',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.5),
                          fontSize: 9,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    sector.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 5),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: Container(
                      height: 5,
                      color: Colors.white.withValues(alpha: 0.08),
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: progress,
                        child: Container(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Colors.cyanAccent, Colors.blue],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${kumulatifKm.toStringAsFixed(0)} / ${sector.targetKm.toStringAsFixed(0)} km',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.4),
                      fontSize: 9,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Icon(
              Icons.chevron_right,
              color: Colors.cyanAccent.withValues(alpha: 0.6),
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
