import 'package:pod_fighter/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:pod_fighter/services/storage_service.dart';
import '../../models/quest_definitions.dart';
import 'package:shared_preferences/shared_preferences.dart';

class QuestsScreen extends StatefulWidget {
  final void Function()? onRewardClaimed;
  final int currentReach;
  const QuestsScreen({super.key, this.onRewardClaimed, this.currentReach = 0});

  @override
  State<QuestsScreen> createState() => _QuestsScreenState();
}

class _QuestsScreenState extends State<QuestsScreen> {
  Map<String, dynamic> progress = {};
  bool loading = true;
  double _currentGoalKm = 150.0;
  final Set<String> _removingIds = {};

  @override
  void initState() {
    super.initState();
    _loadProgress();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadProgress();
  }

  Future<void> _loadProgress() async {
    final prefs = await SharedPreferences.getInstance();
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
    final goalKm = await StorageService.getCurrentGoalKm();
    if (!mounted) return;
    setState(() {
      progress = map;
      _currentGoalKm = goalKm;
      loading = false;
    });
  }

  Future<void> _claimQuest(QuestDefinition quest) async {
    // Start removal animation
    setState(() {
      _removingIds.add(quest.id);
    });
    // Wait for animation to finish
    await Future.delayed(const Duration(milliseconds: 420));
    if (!mounted) return;
    // Award reward
    final prefs = await SharedPreferences.getInstance();
    if (quest.reward != null) {
      await StorageService.addSpaceCoins(quest.reward!.toDouble());
      if (widget.onRewardClaimed != null) {
        widget.onRewardClaimed!();
      }
    }
    // Mark as claimed and remove from animating set
    await prefs.setBool('${quest.id}_claimed', true);
    if (!mounted) return;
    setState(() {
      progress['${quest.id}_claimed'] = true;
      _removingIds.remove(quest.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      body: Builder(
        builder: (context) {
          final visibleQuests = allQuests
              .where((q) => q.isVisible(progress, _currentGoalKm))
              .where(
                (q) => !q.isClaimed(progress) || _removingIds.contains(q.id),
              )
              .toList();
          return Container(
            padding: const EdgeInsets.all(20),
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
            child: SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: ListView.builder(
                      itemCount: visibleQuests.length,
                      itemBuilder: (context, i) {
                        final quest = visibleQuests[i];
                        int collected = 0;
                        if (quest.id.startsWith('reach_')) {
                          collected = progress['${quest.id}_reached'] ?? 0;
                        } else {
                          collected = progress['${quest.id}_collected'] ?? 0;
                        }
                        final claimed = quest.isClaimed(progress);
                        final completed = quest.isCompleted(progress);
                        final progressValue =
                            (quest.target != null && quest.target! > 0)
                            ? (collected / quest.target!).clamp(0.0, 1.0)
                            : 0.0;
                        final isRemoving = _removingIds.contains(quest.id);
                        return AnimatedOpacity(
                          key: ValueKey(quest.id),
                          opacity: isRemoving ? 0.0 : 1.0,
                          duration: const Duration(milliseconds: 380),
                          child: AnimatedSize(
                            duration: const Duration(milliseconds: 380),
                            curve: Curves.easeOut,
                            child: isRemoving
                                ? const SizedBox(
                                    width: double.infinity,
                                    height: 0,
                                  )
                                : Container(
                                    margin: const EdgeInsets.symmetric(
                                      vertical: 8,
                                    ),
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(
                                        alpha: 0.45,
                                      ),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(color: Colors.white10),
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 56,
                                          height: 56,
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                            gradient: const LinearGradient(
                                              colors: [
                                                Color(0xFF1E3C5A),
                                                Color(0xFF0F2027),
                                              ],
                                            ),
                                          ),
                                          child: Padding(
                                            padding: const EdgeInsets.all(8.0),
                                            child: quest.iconAsset.isNotEmpty
                                                ? Image.asset(quest.iconAsset)
                                                : Icon(
                                                    Icons.fastfood,
                                                    color: Colors.orangeAccent,
                                                    size: 36,
                                                  ),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                quest.title,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              const SizedBox(height: 6),
                                              LinearProgressIndicator(
                                                value: progressValue,
                                                backgroundColor: Colors.white12,
                                                color: Colors.cyanAccent,
                                              ),
                                              const SizedBox(height: 6),
                                              Text(
                                                quest.target != null
                                                    ? '$collected / ${quest.target}'
                                                    : '',
                                                style: const TextStyle(
                                                  color: Colors.white70,
                                                ),
                                              ),

                                              // Claim butonu: tamamlanmış ama claim edilmemiş görevler için
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Align(
                                          alignment: Alignment.centerRight,
                                          child: SizedBox(
                                            width: 80,
                                            height: 30,
                                            child:
                                                (() {
                                                  if (quest.id.startsWith(
                                                    'reach_',
                                                  )) {
                                                    debugPrint(
                                                      '[QUESTS] ${quest.id} completed: $completed, claimed: $claimed, progress[reached]: ${progress['${quest.id}_reached']}',
                                                    );
                                                  } else {
                                                    debugPrint(
                                                      '[QUESTS] ${quest.id} completed: $completed, claimed: $claimed, progress[collected]: ${progress['${quest.id}_collected']}',
                                                    );
                                                  }
                                                  return (completed &&
                                                      !claimed);
                                                })()
                                                ? ElevatedButton(
                                                    style: ElevatedButton.styleFrom(
                                                      backgroundColor: Colors
                                                          .blue
                                                          .shade400
                                                          .withAlpha(150),
                                                      foregroundColor:
                                                          Colors.white,
                                                      shape: RoundedRectangleBorder(
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              6,
                                                            ),
                                                        side: BorderSide(
                                                          color: Colors
                                                              .blue
                                                              .shade200,
                                                          width: 2,
                                                        ),
                                                      ),
                                                      elevation: 4,
                                                      minimumSize: const Size(
                                                        80,
                                                        30,
                                                      ),
                                                    ),
                                                    onPressed: () async {
                                                      await _claimQuest(quest);
                                                      setState(() {});
                                                    },
                                                    child: Text(
                                                      AppLocalizations.of(
                                                        context,
                                                      )!.claimed,
                                                      style: TextStyle(
                                                        fontSize: 14,
                                                      ),
                                                    ),
                                                  )
                                                : Container(
                                                    decoration: BoxDecoration(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            6,
                                                          ),
                                                      border: Border.all(
                                                        color: Colors
                                                            .blue
                                                            .shade200,
                                                        width: 2,
                                                      ),
                                                      boxShadow: [
                                                        BoxShadow(
                                                          color: Colors
                                                              .blueAccent
                                                              .withAlpha(150),
                                                          blurRadius: 8,
                                                          spreadRadius: 2,
                                                          offset: const Offset(
                                                            0,
                                                            2,
                                                          ),
                                                        ),
                                                      ],
                                                      gradient: LinearGradient(
                                                        colors: [
                                                          Colors.blue.shade400
                                                              .withAlpha(100),
                                                          Colors
                                                              .cyanAccent
                                                              .shade100
                                                              .withAlpha(25),
                                                          Colors.blue.shade900
                                                              .withAlpha(30),
                                                        ],
                                                        begin: Alignment
                                                            .bottomCenter,
                                                        end:
                                                            Alignment.topCenter,
                                                      ),
                                                    ),
                                                    child: Row(
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .center,
                                                      children: [
                                                        quest
                                                                .iconAsset
                                                                .isNotEmpty
                                                            ? Image.asset(
                                                                'assets/images/coin.png',
                                                                width: 15,
                                                                height: 15,
                                                              )
                                                            : Icon(
                                                                Icons.fastfood,
                                                                color: Colors
                                                                    .white,
                                                                size: 18,
                                                              ),
                                                        SizedBox(width: 4),
                                                        Text(
                                                          quest.reward != null
                                                              ? '${quest.reward}'
                                                              : AppLocalizations.of(
                                                                  context,
                                                                )!.reward,
                                                          style:
                                                              const TextStyle(
                                                                color: Colors
                                                                    .white,
                                                                fontSize: 12,
                                                              ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ), // closes inner Container (ternary else)
                          ), // closes AnimatedSize
                        ); // closes AnimatedOpacity (return)
                      },
                    ),
                  ),
                  // ...existing code...
                  IconButton(
                    icon: const Icon(Icons.refresh, color: Colors.white70),
                    onPressed: () {
                      setState(() {
                        loading = true;
                      });
                      _loadProgress();
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
