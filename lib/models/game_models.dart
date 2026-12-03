// Tıklama efekti
class TapEffect {
  final double x;
  final double y;
  final double time;

  TapEffect({required this.x, required this.y, required this.time});
}

// Floating score (puan gösterimi)
class FloatingScore {
  double x;
  double y;
  int points;
  double time;

  FloatingScore({
    required this.x,
    required this.y,
    required this.points,
    required this.time,
  });
}

// Uzay Mesafe Birimi
enum DistanceUnit {
  meters('m', 1.0),
  kilometers('km', 1000.0),
  astronomicalUnits('AU', 149597870700.0), // 1 AU = ~150 milyon km
  lightYears('ly', 9460730472580800.0); // 1 ışık yılı

  final String symbol;
  final double metersPerUnit;

  const DistanceUnit(this.symbol, this.metersPerUnit);
}

// Reach Meter - Uzayda ne kadar ilerlediğini gösteren sistem
class ReachMeter {
  double totalMeters = 0.0;

  // Oyun süresine göre saniyede kaç metre ilerleyeceğiz
  static const double metersPerSecond = 10000.0; // 10 km/s (uzay hızı!)

  // Mevcut mesafe hangi birimde gösterilecek
  DistanceUnit get currentUnit {
    if (totalMeters < 1000) {
      return DistanceUnit.meters;
    } else if (totalMeters < 10000000) {
      // 10,000 km
      return DistanceUnit.kilometers;
    } else if (totalMeters < 1000000000000) {
      // 1000 AU
      return DistanceUnit.astronomicalUnits;
    } else {
      return DistanceUnit.lightYears;
    }
  }

  // Mesafeyi mevcut birimde al
  double get distanceInCurrentUnit {
    return totalMeters / currentUnit.metersPerUnit;
  }

  // Formatlanmış mesafe string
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

  // Bir sonraki birime ne kadar kaldı (ilerleme %)
  double get progressToNextUnit {
    final nextUnit = _getNextUnit();
    if (nextUnit == null) return 1.0; // Son birime ulaştık

    final currentThreshold = _getUnitThreshold(currentUnit);
    final nextThreshold = _getUnitThreshold(nextUnit);

    if (nextThreshold == currentThreshold) return 1.0;

    return ((totalMeters - currentThreshold) /
            (nextThreshold - currentThreshold))
        .clamp(0.0, 1.0);
  }

  DistanceUnit? _getNextUnit() {
    switch (currentUnit) {
      case DistanceUnit.meters:
        return DistanceUnit.kilometers;
      case DistanceUnit.kilometers:
        return DistanceUnit.astronomicalUnits;
      case DistanceUnit.astronomicalUnits:
        return DistanceUnit.lightYears;
      case DistanceUnit.lightYears:
        return null; // Son birim
    }
  }

  double _getUnitThreshold(DistanceUnit unit) {
    switch (unit) {
      case DistanceUnit.meters:
        return 0;
      case DistanceUnit.kilometers:
        return 1000;
      case DistanceUnit.astronomicalUnits:
        return 10000000;
      case DistanceUnit.lightYears:
        return 1000000000000;
    }
  }

  // Süreyi güncelle ve mesafeyi artır
  void update(double deltaSeconds) {
    totalMeters += metersPerSecond * deltaSeconds;
  }

  // Reset
  void reset() {
    totalMeters = 0.0;
  }

  // Milestone kontrolleri
  List<String> getMilestones() {
    final milestones = <String>[];

    if (totalMeters >= 149597870700 &&
        totalMeters < 149597870700 + metersPerSecond * 2) {
      milestones.add('Reached 1 AU! 🌍');
    }
    if (totalMeters >= 9460730472580800 &&
        totalMeters < 9460730472580800 + metersPerSecond * 2) {
      milestones.add('Light Year! ⭐');
    }

    return milestones;
  }
}

// === UZAY ALTINI (SPACE COIN) SİSTEMİ ===
class SpaceCoinSystem {
  double totalCoins = 0.0;

  SpaceCoinSystem({this.totalCoins = 0.0});

  // Her km için kazanılan coin
  static const double coinsPerKm = 10.0;

  // Oyundan coin kazanma (sabit aralık: 800-1500)
  double calculateCoinsFromDistance(double meters) {
    // Mesafe ne olursa olsun 800-1500 arası random coin
    return 800.0 + (meters % 700); // meters'e göre 800-1500 arası değişken
  }

  // Coin ekle
  void addCoins(double amount) {
    totalCoins += amount;
  }

  // Coin harca
  bool spendCoins(double amount) {
    if (totalCoins >= amount) {
      totalCoins -= amount;
      return true;
    }
    return false;
  }
}

// === MESAFE HEDEFİ SİSTEMİ ===
class DistanceGoalSystem {
  double currentGoalKm = 150.0; // Başlangıç hedefi 150 km
  int upgradeLevel = 0; // Kaç kez yükseltildi

  DistanceGoalSystem({this.upgradeLevel = 0, this.currentGoalKm = 150.0});

  // Hedef mesafe hesaplaması: İlk hedef 150 km, sonra her seviyede 10 km artış (150, 160, 170, ...)
  static double getGoalForLevel(int level) {
    return 150.0 + (level * 10.0);
  }

  // Maksimum seviye: 20000 km'ye kadar (1995 seviye)
  static int get maxLevel => ((20000.0 - 150.0) / 10.0).floor();

  // Yükseltme maliyeti: Her geçişte daha agresif artış
  static double getUpgradeCostForLevel(int level) {
    if (level < 10) return 100.0 + (level * 50.0); // 0-9: 100-550
    if (level < 20) {
      return 1000.0 +
          ((level - 10) * 200.0); // 10-19: 1000-2800 (200km'ye kadar)
    }
    if (level < 50) return 3000.0 + ((level - 20) * 400.0); // 20-49: 3000-15000
    if (level < 100) {
      return 16000.0 + ((level - 50) * 800.0); // 50-99: 16000-56000
    }
    if (level < 200) {
      return 60000.0 + ((level - 100) * 1500.0); // 100-199: 60000-210000
    }
    if (level < 500) {
      return 220000.0 + ((level - 200) * 3000.0); // 200-499: 220000-1120000
    }
    return 1200000.0 + ((level - 500) * 5000.0); // 500+: çok yüksek
  }

  // Mevcut hedefe ulaşıldı mı?
  bool hasReachedGoal(double currentMeters) {
    return currentMeters >= (currentGoalKm * 1000);
  }

  // Bir sonraki seviye var mı?
  bool canUpgrade() {
    return upgradeLevel < maxLevel;
  }

  // Yükseltme maliyeti
  double getUpgradeCost() {
    return getUpgradeCostForLevel(upgradeLevel);
  }

  // Bir sonraki hedef
  double getNextGoalKm() {
    if (upgradeLevel >= maxLevel) return currentGoalKm;
    return getGoalForLevel(upgradeLevel + 1);
  }

  // Hedefe ulaşma yüzdesi
  double getProgressPercentage(double currentMeters) {
    final currentKm = currentMeters / 1000.0;
    return (currentKm / currentGoalKm * 100).clamp(0.0, 100.0);
  }

  // Hedefe ne kadar kaldı
  double getRemainingKm(double currentMeters) {
    final currentKm = currentMeters / 1000.0;
    return (currentGoalKm - currentKm).clamp(0.0, currentGoalKm);
  }

  // Hedef yükselt
  bool upgradeGoal() {
    if (upgradeLevel < maxLevel) {
      upgradeLevel++;
      currentGoalKm = getGoalForLevel(upgradeLevel);
      return true;
    }
    return false;
  }

  // Reset
  void reset() {
    upgradeLevel = 0;
    currentGoalKm = getGoalForLevel(0);
  }
}
