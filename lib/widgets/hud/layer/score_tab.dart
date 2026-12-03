import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pod_fighter/l10n/app_localizations.dart';

class ScoreTab extends StatefulWidget {
  const ScoreTab({super.key});

  @override
  State<ScoreTab> createState() => _ScoreTabState();
}

class _ScoreTabState extends State<ScoreTab> {
  List<int> _scores = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _fetchScores();
  }

  Future<void> _fetchScores() async {
    final prefs = await SharedPreferences.getInstance();
    final scoreList = prefs.getStringList('scoreHistory') ?? [];
    setState(() {
      _scores = scoreList.map((s) => int.tryParse(s) ?? 0).toList();
      _scores.sort((a, b) => b.compareTo(a)); // Descending
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_scores.isEmpty) {
      return Center(
        child: Text(
          'Henüz skor kaydı yok.',
          style: const TextStyle(color: Colors.white70, fontSize: 16),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _scores.length,
      separatorBuilder: (_, __) => const Divider(color: Colors.white24),
      itemBuilder: (context, index) {
        final score = _scores[index];
        return ListTile(
          leading: CircleAvatar(
            backgroundColor: Colors.cyanAccent.withValues(alpha: 0.18),
            child: Text(
              '${index + 1}',
              style: const TextStyle(
                color: Colors.cyanAccent,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          title: Text(
            '${AppLocalizations.of(context)!.score}: $score',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        );
      },
    );
  }
}
