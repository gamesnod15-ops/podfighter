/// Game constants
class GameConstants {
  static const double podSpeed = 0.5;
  static const double bulletSpeed = 1.0;
  static const double rocketSpeed = 1.5;
  static const int maxHealth = 3;
  static const int maxLives = 3;
  static const double podWidth = 0.06;
  static const double podHeight = 0.06;
  static const double bulletWidth = 0.008;
  static const double bulletHeight = 0.02;
  static const double rocketWidth = 0.012;
  static const double rocketHeight = 0.03;
}

/// UI constants
class UIConstants {
  static const double defaultPadding = 16.0;
  static const double defaultMargin = 16.0;
  static const double defaultBorderRadius = 10.0;
  static const double defaultElevation = 4.0;
}

/// Game states
class GameStates {
  static const String playing = 'playing';
  static const String paused = 'paused';
  static const String gameOver = 'gameOver';
  static const String levelComplete = 'levelComplete';
}

/// Upgrade costs
class UpgradeCosts {
  static const int weaponBaseCost = 50;
  static const int rocketBaseCost = 200;
  static const int speedBaseCost = 75;

  static int getWeaponCost(int level) => (level + 1) * weaponBaseCost;
  static int getRocketCost(int level) => (level + 1) * rocketBaseCost;
  static int getSpeedCost(int level) => (level + 1) * speedBaseCost;
}
