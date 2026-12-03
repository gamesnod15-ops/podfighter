import '../base/game_entity.dart';

/// Base class for all enemies
abstract class EnemyEntity extends GameEntity {
  int health;
  int maxHealth;
  int damage;
  double speed;

  EnemyEntity({
    required super.x,
    required super.y,
    required super.width,
    required super.height,
    required this.maxHealth,
    this.damage = 1,
    this.speed = 0.1,
  }) : health = maxHealth;

  /// Take damage
  void takeDamage(int damage) {
    health = (health - damage).clamp(0, maxHealth);
    if (health <= 0) {
      deactivate();
    }
  }

  bool get isDead => health <= 0;

  double get healthPercent => health / maxHealth;

  @override
  void reset() {
    super.reset();
    health = maxHealth;
  }
}
