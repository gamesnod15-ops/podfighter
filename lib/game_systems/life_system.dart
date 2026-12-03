/// Life system for managing pod health and lives
class LifeSystem {
  int currentHealth = 3;
  int maxHealth = 3;
  int livesRemaining = 3;

  bool get isAlive => currentHealth > 0;
  bool get hasLivesRemaining => livesRemaining > 0;

  double get healthPercent => currentHealth / maxHealth;

  void takeDamage(int damage) {
    currentHealth = (currentHealth - damage).clamp(0, maxHealth);
    if (currentHealth <= 0) {
      livesRemaining--;
      if (livesRemaining > 0) {
        currentHealth = maxHealth;
      }
    }
  }

  void heal(int amount) {
    currentHealth = (currentHealth + amount).clamp(0, maxHealth);
  }

  void addLife() {
    livesRemaining++;
  }

  void reset() {
    currentHealth = maxHealth;
  }

  void resetRun() {
    currentHealth = maxHealth;
    livesRemaining = 3;
  }
}
