import 'package:pod_fighter/l10n/app_localizations.dart';
import 'package:flutter/material.dart';

class HintScreen extends StatefulWidget {
  const HintScreen({super.key});

  @override
  State<HintScreen> createState() => _HintScreenState();
}

class _HintScreenState extends State<HintScreen> with TickerProviderStateMixin {
  Map<String, List<Map<String, String>>> _getContent(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return {
      loc.section_game_objects: [
        {'title': loc.obj_coin_title, 'desc': loc.obj_coin_desc},
        {'title': loc.obj_shield_title, 'desc': loc.obj_shield_desc},
        {'title': loc.obj_powerup_title, 'desc': loc.obj_powerup_desc},
      ],
      loc.section_player_actions: [
        {'title': loc.action_tap_title, 'desc': loc.action_tap_desc},
        {'title': loc.action_hold_title, 'desc': loc.action_hold_desc},
        {'title': loc.action_quicktap_title, 'desc': loc.action_quicktap_desc},
      ],
      loc.section_goals_scoring: [
        {'title': loc.goal_distance_title, 'desc': loc.goal_distance_desc},
        {'title': loc.goal_highscore_title, 'desc': loc.goal_highscore_desc},
      ],
      loc.section_tips: [
        {'title': loc.tip_stay_calm_title, 'desc': loc.tip_stay_calm_desc},
        {'title': loc.tip_watch_heat_title, 'desc': loc.tip_watch_heat_desc},
        {'title': loc.tip_use_rewards_title, 'desc': loc.tip_use_rewards_desc},
      ],
    };
  }

  final Map<String, bool> _expanded = {};
  late final TextEditingController _searchController;
  String _query = '';

  @override
  void initState() {
    super.initState();
    // _expanded keys are initialized lazily in build when content is available
    _searchController = TextEditingController()
      ..addListener(() {
        setState(() {
          _query = _searchController.text;
        });
      });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0, top: 8.0),
      child: Text(
        text,
        style: const TextStyle(
          color: Color(0xFF7BE8F8),
          fontSize: 18,
          fontWeight: FontWeight.bold,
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0F0C29), Color(0xFF302B63), Color(0xFF24243e)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 18, 24, 8),
                child: TextField(
                  controller: _searchController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: AppLocalizations.of(context)!.search_hint,
                    hintStyle: const TextStyle(color: Colors.white54),
                    prefixIcon: const Icon(
                      Icons.search,
                      color: Colors.cyanAccent,
                    ),
                    filled: true,
                    fillColor: Colors.white.withValues(alpha: 0.04),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            icon: const Icon(
                              Icons.close,
                              color: Colors.white70,
                            ),
                            onPressed: () => _searchController.clear(),
                          )
                        : null,
                  ),
                ),
              ),

              // content
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 8,
                  ),
                  child: Builder(
                    builder: (context) {
                      final content = _getContent(context);
                      final query = _query.trim().toLowerCase();
                      final Map<String, List<Map<String, String>>> filtered =
                          {};
                      if (query.isEmpty) {
                        filtered.addAll(content);
                      } else {
                        content.forEach((section, items) {
                          final matches = items.where((it) {
                            final t = it['title']!.toLowerCase();
                            final d = it['desc']!.toLowerCase();
                            return t.contains(query) || d.contains(query);
                          }).toList();
                          if (matches.isNotEmpty) filtered[section] = matches;
                        });
                      }

                      // Ensure _expanded keys exist for current content
                      if (_expanded.isEmpty) {
                        content.forEach((section, items) {
                          for (int i = 0; i < items.length; i++) {
                            _expanded['$section-$i'] = false;
                          }
                        });
                      }

                      if (filtered.isEmpty) {
                        return SizedBox(
                          height: 200,
                          child: Center(
                            child: Text(
                              AppLocalizations.of(context)!.no_results_found,
                              style: TextStyle(color: Colors.white70),
                            ),
                          ),
                        );
                      }

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final section in filtered.keys) ...[
                            _sectionTitle(section),
                            for (int i = 0; i < filtered[section]!.length; i++)
                              _accordionItem(
                                '$section-$i',
                                filtered[section]![i]['title']!,
                                filtered[section]![i]['desc']!,
                              ),
                            const SizedBox(height: 8),
                          ],
                        ],
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
