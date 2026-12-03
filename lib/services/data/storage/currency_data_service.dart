import 'package:shared_preferences/shared_preferences.dart';

/// Currency data service for managing in-game currency
class CurrencyDataService {
  static const String _spaceCoinsKey = 'spaceCoins';
  static const String _goldMultiplierKey = 'goldMultiplier';
  static const String _goldMultiplierLevelKey = 'gold_multiplier_level';

  static Future<double> getSpaceCoins() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble(_spaceCoinsKey) ?? 0.0;
  }

  static Future<void> saveSpaceCoins(double coins) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_spaceCoinsKey, coins);
  }

  static Future<void> addSpaceCoins(double amount) async {
    final current = await getSpaceCoins();
    await saveSpaceCoins(current + amount);
  }

  static Future<void> removeSpaceCoins(double amount) async {
    final current = await getSpaceCoins();
    final newAmount = (current - amount).clamp(0.0, current);
    await saveSpaceCoins(newAmount);
  }

  static Future<bool> canAfford(double cost) async {
    final coins = await getSpaceCoins();
    return coins >= cost;
  }

  static Future<double> getGoldMultiplier() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble(_goldMultiplierKey) ?? 1.0;
  }

  static Future<void> saveGoldMultiplier(double multiplier) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_goldMultiplierKey, multiplier);
  }

  static Future<int> getGoldMultiplierLevel() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_goldMultiplierLevelKey) ?? 0;
  }

  static Future<void> setGoldMultiplierLevel(int level) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_goldMultiplierLevelKey, level);
    // Update multiplier based on level
    await saveGoldMultiplier(1.0 + (level * 0.1));
  }
}
