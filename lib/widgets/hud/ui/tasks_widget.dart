import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:pod_fighter/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../models/quest_definitions.dart';

class TasksWidget extends StatefulWidget {
  final int refreshTrigger;
  final int currentReach;
  final double buttonSize;
  final VoidCallback? onModalOpened;
  final VoidCallback? onModalClosed;
  const TasksWidget({
    super.key,
    this.refreshTrigger = 0,
    this.currentReach = 0,
    this.buttonSize = 44.0,
    this.onModalOpened,
    this.onModalClosed,
  });

  @override
  State<TasksWidget> createState() => _TasksWidgetState();
}

class _TasksWidgetState extends State<TasksWidget>
    with SingleTickerProviderStateMixin {
  Map<String, dynamic> _progress = {};
  bool _loading = true;
  late final AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
    _load();
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant TasksWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshTrigger != widget.refreshTrigger) {
      _load();
    }
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final Map<String, dynamic> map = {};
    for (final quest in allQuests) {
      map['${quest.id}_collected'] = prefs.getInt('${quest.id}_collected') ?? 0;
      map['${quest.id}_claimed'] =
          prefs.getBool('${quest.id}_claimed') ?? false;
      if (quest.id.startsWith('reach_')) {
        final reached = prefs.getInt('${quest.id}_reached') ?? 0;
        map['${quest.id}_reached'] = reached;
      }
    }
    await StorageService.getHighestReach();
    if (!mounted) return;
    setState(() {
      _progress = map;
      _loading = false;
    });
  }

  Future<void> _showPanel(
    BuildContext context,
    List<QuestDefinition> visibleQuests,
  ) async {
    widget.onModalOpened?.call();
    await showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'close',
      barrierColor: Colors.black.withValues(alpha: 0.72),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (ctx, _, __) =>
          _HoloPanelDialog(visibleQuests: visibleQuests, progress: _progress),
      transitionBuilder: (ctx, anim, _, child) {
        final curved = CurvedAnimation(
          parent: anim,
          curve: Curves.easeOutCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.94, end: 1).animate(curved),
            child: child,
          ),
        );
      },
    );
    widget.onModalClosed?.call();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const SizedBox.shrink();

    final visibleQuests = allQuests
        .where((q) => q.isVisible(_progress, widget.currentReach.toDouble()))
        .where((q) => !q.isClaimed(_progress))
        .toList();

    if (visibleQuests.isEmpty) return const SizedBox.shrink();

    final hasCompleted = visibleQuests.any((q) => q.isCompleted(_progress));
    final sz = widget.buttonSize;
    // tasks_button.png: circle art inside 12..245 of 256.
    final img = sz * 256 / 233;
    final off = -sz * 12 / 233;
    final badge = sz * 0.42;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _showPanel(context, visibleQuests),
      child: AnimatedBuilder(
        animation: _pulseCtrl,
        builder: (_, __) {
          final pulse = _pulseCtrl.value;
          return SizedBox(
            width: sz,
            height: sz,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // Green pulse when a task is ready to claim.
                if (hasCompleted)
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.greenAccent.withValues(
                              alpha: 0.25 + pulse * 0.35,
                            ),
                            blurRadius: 10 + pulse * 10,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                    ),
                  ),
                Positioned(
                  left: off,
                  top: off,
                  width: img,
                  height: img,
                  child: Image.asset('assets/images/game-hud/tasks_button.png'),
                ),
                Positioned(
                  right: -badge * 0.28,
                  top: -badge * 0.22,
                  width: badge,
                  height: badge,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Image.asset(
                        'assets/images/game-hud/tasks_badge.png',
                        width: badge * 96 / 87,
                        height: badge * 96 / 87,
                        color: hasCompleted ? Colors.greenAccent : null,
                        colorBlendMode: hasCompleted
                            ? BlendMode.modulate
                            : null,
                      ),
                      Text(
                        '${visibleQuests.length}',
                        style: TextStyle(
                          color: const Color(0xFF04202E),
                          fontSize: badge * 0.62,
                          fontWeight: FontWeight.w800,
                          height: 1.0,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ─── Holographic floating panel ───────────────────────────────────────────────

Map<String, List<QuestDefinition>> _groupQuests(List<QuestDefinition> quests) {
  final groups = <String, List<QuestDefinition>>{};
  for (final q in quests) {
    String key;
    if (q.id.startsWith('reach_')) {
      key = 'KM GÖREVLERİ';
    } else if (q.id.startsWith('stone_')) {
      key = 'TAŞ GÖREVLERİ';
    } else if (q.id.startsWith('food_')) {
      key = 'YEMEK GÖREVLERİ';
    } else {
      key = 'DİĞER';
    }
    groups.putIfAbsent(key, () => []);
    groups[key]!.add(q);
  }
  return groups;
}

class _HoloPanelDialog extends StatefulWidget {
  final List<QuestDefinition> visibleQuests;
  final Map<String, dynamic> progress;
  const _HoloPanelDialog({required this.visibleQuests, required this.progress});

  @override
  State<_HoloPanelDialog> createState() => _HoloPanelDialogState();
}

class _HoloPanelDialogState extends State<_HoloPanelDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _scanCtrl;

  @override
  void initState() {
    super.initState();
    _scanCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
  }

  @override
  void dispose() {
    _scanCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final groups = _groupQuests(widget.visibleQuests);
    final groupKeys = groups.keys.toList();
    final screenW = MediaQuery.of(context).size.width;

    return Align(
      alignment: Alignment.center,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 36),
        child: Material(
          color: Colors.transparent,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
              child: Container(
                width: (screenW - 36).clamp(300.0, 400.0),
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.78,
                ),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF001525).withValues(alpha: 0.90),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.cyanAccent.withValues(alpha: 0.50),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.cyanAccent.withValues(alpha: 0.14),
                      blurRadius: 28,
                      spreadRadius: 2,
                    ),
                    BoxShadow(
                      color: const Color(0xFF003366).withValues(alpha: 0.50),
                      blurRadius: 48,
                    ),
                  ],
                ),
                child: Stack(
                  clipBehavior: Clip.hardEdge,
                  children: [
                    // Scan line
                    AnimatedBuilder(
                      animation: _scanCtrl,
                      builder: (_, __) => Positioned(
                        top: _scanCtrl.value * 600,
                        left: 0,
                        right: 0,
                        child: Container(
                          height: 2,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.transparent,
                                Colors.cyanAccent.withValues(alpha: 0.28),
                                Colors.transparent,
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    // Content
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Header
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(
                            children: [
                              Icon(
                                Icons.satellite_alt,
                                color: Colors.cyanAccent,
                                size: 18,
                              ),
                              const SizedBox(width: 10),
                              const Text(
                                'GÖREVLER',
                                style: TextStyle(
                                  color: Colors.cyanAccent,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 3.5,
                                ),
                              ),
                              const Spacer(),
                              Container(
                                width: 22,
                                height: 22,
                                decoration: BoxDecoration(
                                  color: Colors.cyanAccent.withValues(
                                    alpha: 0.15,
                                  ),
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: Text(
                                    '${widget.visibleQuests.length}',
                                    style: TextStyle(
                                      color: Colors.cyanAccent.withValues(
                                        alpha: 0.7,
                                      ),
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Quest list
                        Flexible(
                          child: ListView(
                            shrinkWrap: true,
                            physics: const BouncingScrollPhysics(),
                            children: [
                              for (int g = 0; g < groupKeys.length; g++) ...[
                                if (g > 0)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 4,
                                    ),
                                    child: Container(
                                      height: 1,
                                      color: Colors.cyanAccent.withValues(
                                        alpha: 0.1,
                                      ),
                                    ),
                                  ),
                                _buildGroupHeader(
                                  groupKeys[g],
                                  groups[groupKeys[g]]!,
                                ),
                                ...groups[groupKeys[g]]!.map(_buildQuestCard),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGroupHeader(String title, List<QuestDefinition> quests) {
    IconData icon;
    switch (title) {
      case 'KM GÖREVLERİ':
        icon = Icons.rocket_launch;
        break;
      case 'TAŞ GÖREVLERİ':
        icon = Icons.diamond;
        break;
      case 'YEMEK GÖREVLERİ':
        icon = Icons.restaurant;
        break;
      default:
        icon = Icons.flag;
    }
    final completedHere = quests
        .where((q) => q.isCompleted(widget.progress))
        .length;
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 4),
      child: Row(
        children: [
          Icon(icon, color: Colors.cyanAccent.withValues(alpha: 0.5), size: 13),
          const SizedBox(width: 6),
          Text(
            title,
            style: TextStyle(
              color: Colors.cyanAccent.withValues(alpha: 0.5),
              fontSize: 10,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.5,
            ),
          ),
          const Spacer(),
          Text(
            '$completedHere/${quests.length}',
            style: TextStyle(
              color: Colors.cyanAccent.withValues(alpha: 0.25),
              fontSize: 9,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestCard(QuestDefinition quest) {
    final int target = (quest.target ?? 0) > 0 ? quest.target! : 1;
    final int progressVal = quest.id.startsWith('reach_')
        ? (widget.progress['${quest.id}_reached'] ?? 0)
        : (widget.progress['${quest.id}_collected'] ?? 0);
    final bool completed = quest.isCompleted(widget.progress);
    final Color accent = completed ? Colors.greenAccent : Colors.cyanAccent;
    final double progressValue = (progressVal / target).clamp(0.0, 1.0);

    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
        decoration: BoxDecoration(
          color: completed
              ? Colors.green.withValues(alpha: 0.06)
              : Colors.white.withValues(alpha: 0.03),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: accent.withValues(alpha: completed ? 0.25 : 0.1),
            width: 0.8,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(7),
                gradient: LinearGradient(
                  colors: completed
                      ? [Colors.green.shade700, Colors.teal.shade700]
                      : [Colors.cyan.shade700, Colors.purple.shade700],
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Image.asset(quest.iconAsset),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          quest.title,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.9),
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '$progressVal/$target',
                        style: TextStyle(
                          color: accent,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: Container(
                      height: 4,
                      color: Colors.white.withValues(alpha: 0.06),
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: progressValue,
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: completed
                                  ? [Colors.greenAccent, Colors.teal]
                                  : [Colors.cyanAccent, Colors.blue],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Image.asset(
                        'assets/images/coin.png',
                        width: 10,
                        height: 10,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        '${quest.reward ?? 0}',
                        style: TextStyle(
                          color: Colors.yellowAccent.withValues(alpha: 0.6),
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      if (completed)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.greenAccent.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(3),
                          ),
                          child: Text(
                            'TAMAM',
                            style: TextStyle(
                              color: Colors.greenAccent,
                              fontSize: 7,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
