import 'package:shared_preferences/shared_preferences.dart';

/// Lives service for managing player lives system
class LivesDataService {
  static const String _livesKey = 'currentLives';
  static const String _lastRegenTimeKey = 'lastRegenTime';
  static const int _maxLives = 5;
  static const int _regenTimeMinutes = 30;

  static Future<int> getLives() async {
    final prefs = await SharedPreferences.getInstance();
    _checkRegen();
    return prefs.getInt(_livesKey) ?? _maxLives;
  }

  static Future<void> setLives(int lives) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_livesKey, lives.clamp(0, _maxLives));
  }

  static Future<void> useLive() async {
    final current = await getLives();
    if (current > 0) {
      await setLives(current - 1);
    }
  }

  static Future<void> addLive() async {
    final current = await getLives();
    if (current < _maxLives) {
      await setLives(current + 1);
    }
  }

  static Future<void> _checkRegen() async {
    final prefs = await SharedPreferences.getInstance();
    final lastRegenStr = prefs.getString(_lastRegenTimeKey);
    if (lastRegenStr == null) return;

    final lastRegen = DateTime.parse(lastRegenStr);
    final now = DateTime.now();
    final diff = now.difference(lastRegen);

    if (diff.inMinutes >= _regenTimeMinutes) {
      final lives = (prefs.getInt(_livesKey) ?? 0) + 1;
      if (lives <= _maxLives) {
        await prefs.setInt(_livesKey, lives);
        await prefs.setString(_lastRegenTimeKey, now.toIso8601String());
      }
    }
  }

  static Future<DateTime?> getNextRegenTime() async {
    final prefs = await SharedPreferences.getInstance();
    final lastRegenStr = prefs.getString(_lastRegenTimeKey);
    if (lastRegenStr == null) return null;

    final lastRegen = DateTime.parse(lastRegenStr);
    return lastRegen.add(const Duration(minutes: _regenTimeMinutes));
  }

  static Future<void> resetDailyShield() async {
    final prefs = await SharedPreferences.getInstance();
    final today = DateTime.now().toIso8601String().split('T').first;
    final lastReset = prefs.getString('shield_granted_date');

    if (lastReset != today) {
      await prefs.setString('shield_granted_date', today);
    }
  }

  static Future<bool> isShieldGrantedToday() async {
    final prefs = await SharedPreferences.getInstance();
    final today = DateTime.now().toIso8601String().split('T').first;
    final lastReset = prefs.getString('shield_granted_date') ?? '';
    return lastReset == today;
  }

  static Future<bool> isShieldConsumedToday() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('shield_consumed_today') ?? false;
  }

  static Future<bool> isShieldAvailableToday() async {
    final granted = await isShieldGrantedToday();
    if (!granted) return false;
    final consumed = await isShieldConsumedToday();
    return !consumed;
  }

  static Future<void> consumeShieldToday() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('shield_consumed_today', true);
  }
}
