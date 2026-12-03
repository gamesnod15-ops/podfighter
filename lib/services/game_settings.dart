import 'dart:convert';
import 'dart:io' show gzip;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Player-adjustable game settings, persisted in SharedPreferences.
///
/// Load once at start-up with [load]; the rest of the game reads the
/// synchronous getters on [GameSettings.instance]. Listeners are notified on
/// every change so open screens (and the audio service) react immediately.
class GameSettings extends ChangeNotifier {
  GameSettings._();
  static final GameSettings instance = GameSettings._();

  static const double defaultMusicVolume = 0.7;
  static const double defaultSfxVolume = 0.85;
  static const bool defaultVibration = true;
  static const int defaultGraphicsQuality = 2; // 0 low, 1 medium, 2 high
  static const int defaultFpsLimit = 60;
  static const bool defaultBattleEffects = true;
  static const bool defaultScreenShake = true;
  static const double defaultSensitivity = 0.7;

  static const _kMusic = 'settings.musicVolume';
  static const _kSfx = 'settings.sfxVolume';
  static const _kVibration = 'vibrationEnabled';
  static const _kGraphics = 'settings.graphicsQuality';
  static const _kFps = 'settings.fpsLimit';
  static const _kBattleFx = 'settings.battleEffects';
  static const _kShake = 'settings.screenShake';
  static const _kSensitivity = 'settings.sensitivity';

  double _musicVolume = defaultMusicVolume;
  double _sfxVolume = defaultSfxVolume;
  bool _vibration = defaultVibration;
  int _graphicsQuality = defaultGraphicsQuality;
  int _fpsLimit = defaultFpsLimit;
  bool _battleEffects = defaultBattleEffects;
  bool _screenShake = defaultScreenShake;
  double _sensitivity = defaultSensitivity;

  double get musicVolume => _musicVolume;
  double get sfxVolume => _sfxVolume;
  bool get vibration => _vibration;
  int get graphicsQuality => _graphicsQuality;
  int get fpsLimit => _fpsLimit;
  bool get battleEffects => _battleEffects;
  bool get screenShake => _screenShake;
  double get sensitivity => _sensitivity;

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    // Older builds only had an on/off sound switch: carry "off" over.
    final legacySoundOff = p.getBool('soundEnabled') == false;
    _musicVolume =
        p.getDouble(_kMusic) ?? (legacySoundOff ? 0 : defaultMusicVolume);
    _sfxVolume = p.getDouble(_kSfx) ?? (legacySoundOff ? 0 : defaultSfxVolume);
    if (legacySoundOff) {
      await p.setBool('soundEnabled', true);
      await p.setDouble(_kMusic, _musicVolume);
      await p.setDouble(_kSfx, _sfxVolume);
    }
    _vibration = p.getBool(_kVibration) ?? defaultVibration;
    _graphicsQuality = (p.getInt(_kGraphics) ?? defaultGraphicsQuality).clamp(
      0,
      2,
    );
    final fps = p.getInt(_kFps) ?? defaultFpsLimit;
    _fpsLimit = const [30, 60, 120].contains(fps) ? fps : defaultFpsLimit;
    _battleEffects = p.getBool(_kBattleFx) ?? defaultBattleEffects;
    _screenShake = p.getBool(_kShake) ?? defaultScreenShake;
    _sensitivity = (p.getDouble(_kSensitivity) ?? defaultSensitivity).clamp(
      0.0,
      1.0,
    );
    notifyListeners();
  }

  Future<void> setMusicVolume(double v) async {
    _musicVolume = v.clamp(0.0, 1.0);
    notifyListeners();
    await (await SharedPreferences.getInstance()).setDouble(
      _kMusic,
      _musicVolume,
    );
  }

  Future<void> setSfxVolume(double v) async {
    _sfxVolume = v.clamp(0.0, 1.0);
    notifyListeners();
    await (await SharedPreferences.getInstance()).setDouble(_kSfx, _sfxVolume);
  }

  Future<void> setVibration(bool v) async {
    _vibration = v;
    notifyListeners();
    await (await SharedPreferences.getInstance()).setBool(_kVibration, v);
  }

  Future<void> setGraphicsQuality(int q) async {
    _graphicsQuality = q.clamp(0, 2);
    notifyListeners();
    await (await SharedPreferences.getInstance()).setInt(
      _kGraphics,
      _graphicsQuality,
    );
  }

  Future<void> setFpsLimit(int fps) async {
    if (!const [30, 60, 120].contains(fps)) return;
    _fpsLimit = fps;
    notifyListeners();
    await (await SharedPreferences.getInstance()).setInt(_kFps, fps);
  }

  Future<void> setBattleEffects(bool v) async {
    _battleEffects = v;
    notifyListeners();
    await (await SharedPreferences.getInstance()).setBool(_kBattleFx, v);
  }

  Future<void> setScreenShake(bool v) async {
    _screenShake = v;
    notifyListeners();
    await (await SharedPreferences.getInstance()).setBool(_kShake, v);
  }

  Future<void> setSensitivity(double v) async {
    _sensitivity = v.clamp(0.0, 1.0);
    notifyListeners();
    await (await SharedPreferences.getInstance()).setDouble(
      _kSensitivity,
      _sensitivity,
    );
  }

  Future<void> resetToDefaults() async {
    _musicVolume = defaultMusicVolume;
    _sfxVolume = defaultSfxVolume;
    _vibration = defaultVibration;
    _graphicsQuality = defaultGraphicsQuality;
    _fpsLimit = defaultFpsLimit;
    _battleEffects = defaultBattleEffects;
    _screenShake = defaultScreenShake;
    _sensitivity = defaultSensitivity;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setDouble(_kMusic, _musicVolume);
    await p.setDouble(_kSfx, _sfxVolume);
    await p.setBool(_kVibration, _vibration);
    await p.setInt(_kGraphics, _graphicsQuality);
    await p.setInt(_kFps, _fpsLimit);
    await p.setBool(_kBattleFx, _battleEffects);
    await p.setBool(_kShake, _screenShake);
    await p.setDouble(_kSensitivity, _sensitivity);
  }

  // ───────────────────────────── Save backup ─────────────────────────────

  static const _backupPrefix = 'PODSAVE1:';

  /// Every saved value of the game (progress, coins, skins, settings) packed
  /// into one text code the player can store anywhere and restore later.
  static Future<String> exportSaveCode() async {
    final p = await SharedPreferences.getInstance();
    final data = <String, List<Object?>>{};
    for (final k in p.getKeys()) {
      final v = p.get(k);
      if (v is bool) {
        data[k] = ['b', v];
      } else if (v is int) {
        data[k] = ['i', v];
      } else if (v is double) {
        data[k] = ['d', v];
      } else if (v is String) {
        data[k] = ['s', v];
      } else if (v is List) {
        data[k] = ['l', v.map((e) => e.toString()).toList()];
      }
    }
    final bytes = gzip.encode(utf8.encode(jsonEncode(data)));
    return '$_backupPrefix${base64Encode(bytes)}';
  }

  /// Restores a code made by [exportSaveCode]. Returns false if the code is
  /// not a valid save.
  static Future<bool> importSaveCode(String code) async {
    final trimmed = code.trim();
    if (!trimmed.startsWith(_backupPrefix)) return false;
    final Map<String, dynamic> data;
    try {
      final bytes = base64Decode(trimmed.substring(_backupPrefix.length));
      data =
          jsonDecode(utf8.decode(gzip.decode(bytes))) as Map<String, dynamic>;
    } catch (_) {
      return false;
    }
    final p = await SharedPreferences.getInstance();
    await p.clear();
    for (final e in data.entries) {
      final entry = e.value as List<dynamic>;
      final v = entry[1];
      switch (entry[0]) {
        case 'b':
          await p.setBool(e.key, v as bool);
        case 'i':
          await p.setInt(e.key, (v as num).toInt());
        case 'd':
          await p.setDouble(e.key, (v as num).toDouble());
        case 's':
          await p.setString(e.key, v as String);
        case 'l':
          await p.setStringList(e.key, (v as List).cast<String>());
      }
    }
    await instance.load();
    return true;
  }
}
