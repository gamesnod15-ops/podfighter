import 'package:flutter/material.dart';
import 'package:pod_fighter/l10n/app_localizations.dart';
import 'package:pod_fighter/widgets/hud/layer/score_tab.dart';

class StoryInfoTabDialog extends StatefulWidget {
  const StoryInfoTabDialog({super.key});

  @override
  State<StoryInfoTabDialog> createState() => _StoryInfoTabDialogState();
}

class _StoryInfoTabDialogState extends State<StoryInfoTabDialog> {
  final Map<String, bool> _expanded = {};

  String _getStoryDesc(AppLocalizations loc, int i) {
    switch (i) {
      case 1:
        return loc.story1;
      case 2:
        return loc.story2;
      case 3:
        return loc.story3;
      case 4:
        return loc.story4;
      case 5:
        return loc.story5;
      case 6:
        return loc.story6;
      default:
        return '';
    }
  }

  String _getCharacterDesc(AppLocalizations loc, int i) {
    switch (i) {
      case 1:
        return loc.character1;
      case 2:
        return loc.character2;
      case 3:
        return loc.character3;
      default:
        return '';
    }
  }

  String _getStoryTitle(AppLocalizations loc, int i) {
    switch (i) {
      case 1:
        return loc.story1Title;
      case 2:
        return loc.story2Title;
      case 3:
        return loc.story3Title;
      case 4:
        return loc.story4Title;
      case 5:
        return loc.story5Title;
      case 6:
        return loc.story6Title;
      default:
        return '';
    }
  }

  String _getCharacterTitle(AppLocalizations loc, int i) {
    switch (i) {
      case 1:
        return loc.character1Title;
      case 2:
        return loc.character2Title;
      case 3:
        return loc.character3Title;
      default:
        return '';
    }
  }

  String _getVehicleTitle(AppLocalizations loc, int i) {
    switch (i) {
      case 1:
        return loc.vehicle1Title;
      case 2:
        return loc.vehicle2Title;
      default:
        return '';
    }
  }

  String _getVehicleDesc(AppLocalizations loc, int i) {
    switch (i) {
      case 1:
        return loc.vehicle1;
      case 2:
        return loc.vehicle2;
      default:
        return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(24),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Colors.cyanAccent.withValues(alpha: 0.25),
              Colors.blue.withValues(alpha: 0.18),
              Colors.purple.withValues(alpha: 0.22),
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
          length: 4,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 16, left: 16, right: 8),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: Colors.cyanAccent,
                      size: 22,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      loc.storyInfoDialogTitle,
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
                tabs: [
                  Tab(text: loc.storyTabTitle),
                  Tab(text: loc.characterTabTitle),
                  Tab(text: loc.vehicleTabTitle),
                  Tab(text: loc.score),
                ],
              ),
              SizedBox(
                height: 320,
                child: TabBarView(
                  children: [
                    // Hikaye sekmesi
                    ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        for (var i = 1; i <= 6; i++)
                          _accordionItem(
                            'story$i',
                            _getStoryTitle(loc, i),
                            _getStoryDesc(loc, i),
                          ),
                      ],
                    ),
                    // Karakterler sekmesi
                    ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        for (var i = 1; i <= 3; i++)
                          _accordionItem(
                            'character$i',
                            _getCharacterTitle(loc, i),
                            _getCharacterDesc(loc, i),
                          ),
                      ],
                    ),
                    // Araçlar sekmesi
                    ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        for (var i = 1; i <= 2; i++)
                          _accordionItem(
                            'vehicle$i',
                            _getVehicleTitle(loc, i),
                            _getVehicleDesc(loc, i),
                          ),
                      ],
                    ),
                    // Sıralama sekmesi (Score leaderboard)
                    const ScoreTab(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _accordionItem(String key, String title, String desc) {
    final isOpen = _expanded[key] ?? false;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF071727), Color(0xFF0F2A36)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () => setState(() => _expanded[key] = !isOpen),
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 12.0,
                vertical: 14.0,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  AnimatedRotation(
                    turns: isOpen ? 0.125 : 0.0,
                    duration: const Duration(milliseconds: 200),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: Colors.cyanAccent.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.cyanAccent.withValues(alpha: 0.18),
                        ),
                      ),
                      child: Icon(
                        isOpen ? Icons.remove : Icons.add,
                        color: Colors.cyanAccent,
                        size: 18,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox.shrink(),
            secondChild: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 14.0,
                vertical: 12.0,
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  desc,
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ),
            ),
            crossFadeState: isOpen
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 200),
          ),
        ],
      ),
    );
  }
}
