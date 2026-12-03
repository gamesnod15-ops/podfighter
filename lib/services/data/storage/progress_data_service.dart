import 'package:shared_preferences/shared_preferences.dart';

/// Progress data service for managing game progress and goals
class ProgressDataService {
  static const String _highestReachKey = 'highestReach';
  static const String _currentGoalKmKey = 'currentGoalKm';
  static const String _kumulatifMesafeKey = 'kumulatifMesafe';
  static const String _tamamlananSektorlerKey = 'tamamlananSektorler';
  static const String _goalUpgradeLevelKey = 'goalUpgradeLevel';

  static Future<double> getHighestReach() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble(_highestReachKey) ?? 0.0;
  }

  static Future<void> saveHighestReach(double meters) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_highestReachKey, meters);
  }

  static Future<double> getKumulatifMesafe() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble(_kumulatifMesafeKey) ?? 0.0;
  }

  static Future<void> saveKumulatifMesafe(double km) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_kumulatifMesafeKey, km);
  }

  static Future<double> getCurrentGoalKm() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble(_currentGoalKmKey) ?? 150.0;
  }

  static Future<void> setCurrentGoalKm(double km) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_currentGoalKmKey, km);
  }

  static Future<int> getGoalUpgradeLevel() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_goalUpgradeLevelKey) ?? 0;
  }

  static Future<void> setGoalUpgradeLevel(int level) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_goalUpgradeLevelKey, level);
  }

  static Future<List<int>> getTamamlananSektorler() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_tamamlananSektorlerKey) ?? [];
    return raw.map((e) => int.tryParse(e) ?? 0).toList();
  }

  static Future<void> addTamamlananSektor(int sectorId) async {
    final prefs = await SharedPreferences.getInstance();
    final sectors = await getTamamlananSektorler();
    if (!sectors.contains(sectorId)) {
      sectors.add(sectorId);
      await prefs.setStringList(
        _tamamlananSektorlerKey,
        sectors.map((e) => e.toString()).toList(),
      );
    }
  }

  // === GENERIC INT GETTERS/SETTERS (for quest system) ===
  static Future<int?> getInt(String key) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(key);
  }

  static Future<void> setInt(String key, int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(key, value);
  }

  // === QUEST PROGRESS TRACKING ===
  static Future<void> addAllQuestProgress({
    int stone = 0,
    int reach = 0,
    int food = 0,
    int level = 1,
  }) async {
    final prefs = await SharedPreferences.getInstance();

    // Taş görevleri (500'den 5000'e kadar)
    if (stone > 0) {
      for (int i = 1; i <= 10; i++) {
        final questKey = 'stone_${i}_collected';
        final currentQuestStones = prefs.getInt(questKey) ?? 0;
        await prefs.setInt(questKey, currentQuestStones + stone);
      }
    }

    // Mesafe görevleri (300'den 5000'e kadar, 100km aralıklarla)
    if (reach > 0) {
      final List<int> kmGoals = List.generate(48, (i) => 300 + i * 100);
      for (int i = 0; i < kmGoals.length; i++) {
        final questKeyReached = 'reach_${i + 1}_reached';
        await prefs.setInt(questKeyReached, reach);
      }
    }

    // Yemek görevleri (10'dan 100'e kadar, 10'ar 10'ar)
    if (food > 0) {
      for (int i = 1; i <= 10; i++) {
        final questKey = 'food_${i}_collected';
        final currentQuestFood = prefs.getInt(questKey) ?? 0;
        await prefs.setInt(questKey, currentQuestFood + food);
      }
    }
  }
}
