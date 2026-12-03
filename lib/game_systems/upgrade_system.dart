/// Upgrade system for managing pod upgrades
class UpgradeSystem {
  int weaponLevel = 0; // 0-5
  int rocketLevel = 0; // 0-3
  int speedLevel = 0; // 0-10

  int get bulletDamage => 1 + (weaponLevel ~/ 2);
  int get rocketDamage => 3 + (rocketLevel * 2);
  double get speedMultiplier => 1.0 + (speedLevel * 0.1);

  int getWeaponUpgradeCost() => (weaponLevel + 1) * 50;
  int getRocketUpgradeCost() => (rocketLevel + 1) * 200;
  int getSpeedUpgradeCost() => (speedLevel + 1) * 75;

  bool canUpgradeWeapon() => weaponLevel < 5;
  bool canUpgradeRocket() => rocketLevel < 3;
  bool canUpgradeSpeed() => speedLevel < 10;

  void upgradeWeapon() {
    if (canUpgradeWeapon()) weaponLevel++;
  }

  void upgradeRocket() {
    if (canUpgradeRocket()) rocketLevel++;
  }

  void upgradeSpeed() {
    if (canUpgradeSpeed()) speedLevel++;
  }

  void reset() {
    weaponLevel = 0;
    rocketLevel = 0;
    speedLevel = 0;
  }
}
