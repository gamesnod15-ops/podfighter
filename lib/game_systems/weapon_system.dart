/// Weapon system for managing pod weapons and upgrades
class WeaponSystem {
  int bulletLevel = 0; // 0-5
  int rocketLevel = 0; // 0-3

  int get bulletDamage => 1 + (bulletLevel ~/ 2);
  double get bulletFireRate => 0.15 - (bulletLevel * 0.01).clamp(0, 0.1);

  int get rocketDamage => 3 + (rocketLevel * 2);
  double get rocketFireRate => 2.5 - (rocketLevel * 0.3);

  bool get canUpgradeBullets => bulletLevel < 5;
  bool get canUpgradeRockets => rocketLevel < 3;

  int getBulletUpgradeCost() => (bulletLevel + 1) * 50;
  int getRocketUpgradeCost() => (rocketLevel + 1) * 200;

  void upgradeBullets() {
    if (canUpgradeBullets) bulletLevel++;
  }

  void upgradeRockets() {
    if (canUpgradeRockets) rocketLevel++;
  }

  void reset() {
    bulletLevel = 0;
    rocketLevel = 0;
  }
}
