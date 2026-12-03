import 'package:flutter/material.dart';

/// Offset extensions
extension OffsetExtensions on Offset {
  double distanceTo(Offset other) {
    return (this - other).distance;
  }

  double angleTo(Offset other) {
    return (other - this).direction;
  }

  bool isNear(Offset other, double radius) {
    return distanceTo(other) < radius;
  }

  Offset clamp(double minX, double maxX, double minY, double maxY) {
    return Offset(dx.clamp(minX, maxX), dy.clamp(minY, maxY));
  }
}

/// Double extensions
extension DoubleExtensions on double {
  bool isZero({double tolerance = 1e-10}) {
    return abs() < tolerance;
  }

  bool isNear(double other, {double tolerance = 1e-10}) {
    return (this - other).abs() < tolerance;
  }

  double normalized() {
    if (isZero()) return 0.0;
    return sign;
  }
}

/// List extensions
extension ListExtensions<T> on List<T> {
  void removeWhereInPlace(bool Function(T) test) {
    removeWhere(test);
  }

  T? firstWhereOrNull(bool Function(T) test) {
    try {
      return firstWhere(test);
    } catch (e) {
      return null;
    }
  }
}

/// Rect extensions
extension RectExtensions on Rect {
  bool overlapsCircle(Offset center, double radius) {
    return contains(center) ||
        (center.dx >= left - radius && center.dx <= right + radius) &&
            (center.dy >= top - radius && center.dy <= bottom + radius);
  }

  Offset get center => Offset(left + width / 2, top + height / 2);

  Rect expand(double amount) {
    return inflate(amount);
  }
}
