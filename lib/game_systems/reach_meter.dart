
/// Distance unit enum for reach meter
enum DistanceUnit {
  meters('m', 1.0),
  kilometers('km', 1000.0),
  astronomicalUnits('AU', 149597870700.0),
  lightYears('ly', 9460730472580800.0);

  final String symbol;
  final double metersPerUnit;

  const DistanceUnit(this.symbol, this.metersPerUnit);
}

/// Reach meter system tracking distance traveled in space
class ReachMeter {
  double totalMeters = 0.0;

  static const double metersPerSecond = 10000.0;

  DistanceUnit get currentUnit {
    if (totalMeters < 1000) {
      return DistanceUnit.meters;
    } else if (totalMeters < 10000000) {
      return DistanceUnit.kilometers;
    } else if (totalMeters < 1000000000000) {
      return DistanceUnit.astronomicalUnits;
    } else {
      return DistanceUnit.lightYears;
    }
  }

  double get distanceInCurrentUnit {
    return totalMeters / currentUnit.metersPerUnit;
  }

  String get formattedDistance {
    final value = distanceInCurrentUnit;
    if (currentUnit == DistanceUnit.meters) {
      return '${value.toStringAsFixed(0)} ${currentUnit.symbol}';
    } else if (currentUnit == DistanceUnit.kilometers) {
      return '${value.toStringAsFixed(1)} ${currentUnit.symbol}';
    } else if (currentUnit == DistanceUnit.astronomicalUnits) {
      return '${value.toStringAsFixed(3)} ${currentUnit.symbol}';
    } else {
      return '${value.toStringAsFixed(6)} ${currentUnit.symbol}';
    }
  }

  void update(double deltaTime) {
    totalMeters += metersPerSecond * deltaTime;
  }

  void addDistance(double meters) {
    totalMeters += meters;
  }

  void reset() {
    totalMeters = 0.0;
  }
}
