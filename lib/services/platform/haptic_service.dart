import 'package:vibration/vibration.dart';

/// Haptic feedback service for vibration
class HapticService {
  static Future<void> lightVibration() async {
    await Vibration.vibrate(duration: 50);
  }

  static Future<void> strongVibration() async {
    await Vibration.vibrate(duration: 200);
  }

  static Future<void> customVibration(List<int> pattern) async {
    await Vibration.vibrate(pattern: pattern);
  }
}
