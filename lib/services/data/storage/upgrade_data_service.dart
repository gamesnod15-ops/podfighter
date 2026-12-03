import 'package:shared_preferences/shared_preferences.dart';

/// Upgrade data service for managing upgrade levels
class UpgradeDataService {
  static const String _weaponLevelKey = 'weapon_level';
  static const String _rocketLevelKey = 'rocket_level';
  static const String _speedLevelKey = 'pod_speed_level';

  static Future<int> getWeaponLevel() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_weaponLevelKey) ?? 1;
  }

  static Future<void> setWeaponLevel(int level) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_weaponLevelKey, level);
  }

  static Future<int> getRocketLevel() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_rocketLevelKey) ?? 0;
  }

  static Future<void> setRocketLevel(int level) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_rocketLevelKey, level);
  }

  static Future<int> getSpeedLevel() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_speedLevelKey) ?? 0;
  }

  static Future<void> setSpeedLevel(int level) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_speedLevelKey, level);
  }

  static Future<int> getInt(String key) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(key) ?? 0;
  }
}
