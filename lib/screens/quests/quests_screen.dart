import 'package:flutter/material.dart';
import 'package:pod_fighter/services/storage_service.dart';
import 'package:pod_fighter/widgets/dialogs/holographic_tab_dialog.dart'
    show QuestFrame, QuestProgressBar, formatThousands, kQuestUi;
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
    if (_removingIds.contains(quest.id)) return;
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

  /// Panel icon for each quest family.
  String _iconFor(QuestDefinition quest) {
    if (quest.id.startsWith('reach_')) return '$kQuestUi/ic_rocket.png';
    if (quest.id.startsWith('stone_')) return '$kQuestUi/ic_crystal.png';
    if (quest.id.startsWith('food_')) return '$kQuestUi/ic_food.png';
    return quest.iconAsset;
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF4FD8FF)),
      );
    }
    final visibleQuests = allQuests
        .where((q) => q.isVisible(progress, _currentGoalKm))
        .where((q) => !q.isClaimed(progress) || _removingIds.contains(q.id))
        .toList();

    return Column(
      children: [
        Expanded(
          // Soft fade where the list scrolls under the bottom edge.
          child: ShaderMask(
            shaderCallback: (r) => const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.white, Colors.white, Colors.transparent],
              stops: [0.0, 0.9, 1.0],
            ).createShader(r),
            blendMode: BlendMode.dstIn,
            child: ListView.builder(
              padding: EdgeInsets.zero,
              itemCount: visibleQuests.length,
              itemBuilder: (context, i) {
                final quest = visibleQuests[i];
                final collected =
                    (quest.id.startsWith('reach_')
                            ? progress['${quest.id}_reached']
                            : progress['${quest.id}_collected'])
                        as int? ??
                    0;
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
                        ? const SizedBox(width: double.infinity, height: 0)
                        : Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _QuestRow(
                              icon: _iconFor(quest),
                              title: quest.title,
                              progress: progressValue,
                              countText: quest.target != null
                                  ? '${formatThousands(context, collected)} / ${formatThousands(context, quest.target!)}'
                                  : '',
                              reward: quest.reward,
                              canClaim: completed && !claimed,
                              onClaim: () => _claimQuest(quest),
                            ),
                          ),
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 6),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            setState(() => loading = true);
            _loadProgress();
          },
          child: Padding(
            padding: const EdgeInsets.all(2),
            child: Image.asset(
              '$kQuestUi/ic_refresh.png',
              width: 44,
              height: 44,
            ),
          ),
        ),
      ],
    );
  }
}

class _QuestRow extends StatelessWidget {
  final String icon;
  final String title;
  final double progress;
  final String countText;
  final int? reward;
  final bool canClaim;
  final VoidCallback onClaim;

  const _QuestRow({
    required this.icon,
    required this.title,
    required this.progress,
    required this.countText,
    required this.reward,
    required this.canClaim,
    required this.onClaim,
  });

  @override
  Widget build(BuildContext context) {
    return QuestFrame(
      asset: 'card_quest.png',
      slice: const Rect.fromLTRB(44, 44, 643, 69),
      scale: 2.6,
      padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
      child: Row(
        children: [
          SizedBox(
            width: 58,
            height: 58,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                  child: Image.asset(
                    '$kQuestUi/icon_frame.png',
                    fit: BoxFit.fill,
                  ),
                ),
                Image.asset(
                  icon,
                  width: 42,
                  height: 42,
                  errorBuilder: (_, _, _) => const Icon(
                    Icons.star_rounded,
                    color: Color(0xFF4FD8FF),
                    size: 32,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    title,
                    maxLines: 1,
                    softWrap: false,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      height: 1.15,
                    ),
                  ),
                ),
                const SizedBox(height: 7),
                QuestProgressBar(value: progress, height: 8),
                const SizedBox(height: 5),
                Text(
                  countText,
                  style: const TextStyle(
                    color: Color(0xFFB8CBEA),
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          canClaim
              ? _ClaimButton(onTap: onClaim)
              : _RewardBadge(reward: reward),
        ],
      ),
    );
  }
}

const double _kBtnW = 102;
const double _kBtnH = 38;

class _RewardBadge extends StatelessWidget {
  final int? reward;
  const _RewardBadge({required this.reward});

  @override
  Widget build(BuildContext context) {
    return QuestFrame(
      asset: 'btn_blue.png',
      slice: const Rect.fromLTRB(30, 30, 135, 37),
      scale: 2.0,
      width: _kBtnW,
      height: _kBtnH,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('$kQuestUi/ic_coin.png', width: 22, height: 22),
            const SizedBox(width: 6),
            Text(
              reward != null ? formatThousands(context, reward!) : 'Ödül',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ClaimButton extends StatelessWidget {
  final VoidCallback onTap;
  const _ClaimButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    // Ready-made "Ödülü Al" button from the asset pack.
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Image.asset(
        '$kQuestUi/btn_claim.png',
        width: _kBtnW,
        height: _kBtnW * 67 / 178,
        fit: BoxFit.fill,
        filterQuality: FilterQuality.medium,
      ),
    );
  }
}
