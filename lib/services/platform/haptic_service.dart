import 'package:vibration/vibration.dart';

import '../game_settings.dart';

/// Haptic feedback service for vibration (respects the Titreşim setting).
class HapticService {
  static bool get _on => GameSettings.instance.vibration;

  static Future<void> lightVibration() async {
    if (!_on) return;
    try {
      await Vibration.vibrate(duration: 40, amplitude: 90);
    } catch (_) {}
  }

  static Future<void> strongVibration() async {
    if (!_on) return;
    try {
      await Vibration.vibrate(duration: 220, amplitude: 255);
    } catch (_) {}
  }

  static Future<void> customVibration(List<int> pattern) async {
    if (!_on) return;
    try {
      await Vibration.vibrate(pattern: pattern);
    } catch (_) {}
  }
}
