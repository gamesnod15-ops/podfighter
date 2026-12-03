import 'dart:math';
import 'package:flutter/foundation.dart';

/// Math utilities for game calculations
class MathUtils {
  static double distance(double x1, double y1, double x2, double y2) {
    return sqrt(pow(x2 - x1, 2) + pow(y2 - y1, 2));
  }

  static double angle(double x1, double y1, double x2, double y2) {
    return atan2(y2 - y1, x2 - x1);
  }

  static double clamp(double value, double min, double max) {
    if (value < min) return min;
    if (value > max) return max;
    return value;
  }

  static double lerp(double a, double b, double t) {
    return a + (b - a) * t;
  }

  static double smoothstep(double t) {
    return t * t * (3.0 - 2.0 * t);
  }
}

/// Device utilities
class DeviceUtils {
  static const double mobileMaxWidth = 600;
  static const double tabletMaxWidth = 1024;

  static bool isMobile(double width) => width < mobileMaxWidth;
  static bool isTablet(double width) =>
      width >= mobileMaxWidth && width < tabletMaxWidth;
  static bool isDesktop(double width) => width >= tabletMaxWidth;
}

/// Logger utility
class Logger {
  static void debug(String message) {
    debugPrint('[DEBUG] $message');
  }

  static void info(String message) {
    debugPrint('[INFO] $message');
  }

  static void warning(String message) {
    debugPrint('[WARNING] $message');
  }

  static void error(String message, [Object? error]) {
    debugPrint('[ERROR] $message');
    if (error != null) debugPrint('$error');
  }
}
