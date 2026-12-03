import 'package:shared_preferences/shared_preferences.dart';

/// Score data service for managing game scores
class ScoreDataService {
  static const String _highScoreKey = 'highScore';
  static const String _scoreHistoryKey = 'scoreHistory';

  static Future<int> getHighScore() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_highScoreKey) ?? 0;
  }

  static Future<void> saveHighScore(int score) async {
    final prefs = await SharedPreferences.getInstance();
    final current = await getHighScore();
    if (score > current) {
      await prefs.setInt(_highScoreKey, score);
    }
  }

  static Future<void> saveScoreToHistory(int score) async {
    final prefs = await SharedPreferences.getInstance();
    final history = prefs.getStringList(_scoreHistoryKey) ?? [];
    history.add('${DateTime.now().toIso8601String()}|$score');
    // Keep only last 100 scores
    if (history.length > 100) {
      history.removeAt(0);
    }
    await prefs.setStringList(_scoreHistoryKey, history);
  }

  static Future<List<int>> getScoreHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final history = prefs.getStringList(_scoreHistoryKey) ?? [];
    return history
        .map((e) => int.tryParse(e.split('|').last) ?? 0)
        .toList()
        .reversed
        .toList();
  }

  static Future<void> addAllQuestProgress({
    required int reach,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    // Add reach to various quest progress keys
    await prefs.setInt('total_reach', (await getTotalReach()) + reach);
  }

  static Future<int> getTotalReach() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt('total_reach') ?? 0;
  }
}
