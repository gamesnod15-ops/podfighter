import 'package:shared_preferences/shared_preferences.dart';

/// Preference data service for managing user preferences and settings
class PreferenceDataService {
  static const String _soundEnabledKey = 'soundEnabled';
  static const String _vibrationEnabledKey = 'vibrationEnabled';
  static const String _languageKey = 'language';
  static const String _isFirstLaunchKey = 'isFirstLaunch';

  static Future<bool> isSoundEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_soundEnabledKey) ?? true;
  }

  static Future<void> setSoundEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_soundEnabledKey, enabled);
  }

  static Future<bool> isVibrationEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_vibrationEnabledKey) ?? true;
  }

  static Future<void> setVibrationEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_vibrationEnabledKey, enabled);
  }

  static Future<String> getLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_languageKey) ?? 'tr';
  }

  static Future<void> setLanguage(String language) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_languageKey, language);
  }

  static Future<bool> isFirstLaunch() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_isFirstLaunchKey) ?? true;
  }

  static Future<void> setFirstLaunchDone() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_isFirstLaunchKey, false);
  }

  static Future<bool> isLevelTutorialShown(int level) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('tutorial_level_$level') ?? false;
  }

  static Future<void> setLevelTutorialShown(int level, bool shown) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('tutorial_level_$level', shown);
  }

  static Future<bool> isadFreeActive() async {
    final prefs = await SharedPreferences.getInstance();
    final expiryTime = prefs.getInt('ad_free_expiry') ?? 0;
    final now = DateTime.now().millisecondsSinceEpoch;
    return expiryTime > now;
  }

  static Future<void> activateAdFree(Duration duration) async {
    final prefs = await SharedPreferences.getInstance();
    final expiryTime =
        DateTime.now().add(duration).millisecondsSinceEpoch;
    await prefs.setInt('ad_free_expiry', expiryTime);
  }
}
