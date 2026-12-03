import 'package:flutter/material.dart';
import '../base/game_entity.dart';

/// Player-controlled Pod entity
class PodEntity extends GameEntity {
  int health;
  int maxHealth;
  bool isShielded;
  double roll; // Rotation for tilting animation
  double targetRoll;
  double rotationSpeed = 5.0;
  String? activeSkinAsset;

  PodEntity({
    required super.x,
    required super.y,
    this.maxHealth = 3,
    this.isShielded = false,
    this.activeSkinAsset,
  }) : health = maxHealth,
       roll = 0.0,
       targetRoll = 0.0,
       super(width: 0.06, height: 0.06, isActive: true);

  /// Take damage from enemy or projectile
  void takeDamage(int damage) {
    if (isShielded) {
      isShielded = false;
      return;
    }
    health = (health - damage).clamp(0, maxHealth);
  }

  /// Heal pod
  void heal(int amount) {
    health = (health + amount).clamp(0, maxHealth);
  }

  /// Activate shield
  void activateShield() {
    isShielded = true;
  }

  /// Update pod movement and rotation
  @override
  void update(double deltaTime) {
    super.update(deltaTime);

    // Smooth rotation towards target roll
    if ((roll - targetRoll).abs() > 0.01) {
      roll += (targetRoll - roll) * rotationSpeed * deltaTime;
    } else {
      roll = targetRoll;
    }

    // Keep pod in bounds
    if (x < 0) x = 0;
    if (x > 1.0 - width) x = 1.0 - width;
    if (y < 0) y = 0;
    if (y > 1.0 - height) y = 1.0 - height;
  }

  /// Set target position for smooth movement
  void setTargetX(double targetX) {
    // Smooth movement will be handled by motor/input system
  }

  /// Set pod rotation target
  void setRotation(double angle) {
    targetRoll = angle.clamp(-0.3, 0.3);
  }

  /// Check if pod is dead
  bool get isDead => health <= 0;

  /// Get health percentage
  double get healthPercent => health / maxHealth;

  @override
  void render(Canvas canvas, Size screenSize) {
    final paint = Paint()..color = Colors.cyan;
    final rect = Rect.fromLTWH(
      x * screenSize.width,
      y * screenSize.height,
      width * screenSize.width,
      height * screenSize.height,
    );

    // Draw pod body (simple circle for now)
    canvas.save();
    canvas.translate(rect.center.dx, rect.center.dy);
    canvas.rotate(roll);
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset.zero,
        width: rect.width,
        height: rect.height,
      ),
      paint,
    );
    canvas.restore();

    // Draw health indicator
    if (isShielded) {
      final shieldPaint = Paint()
        ..color = Colors.blue.withValues(alpha: 0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;
      canvas.drawCircle(rect.center, rect.width / 2 + 3, shieldPaint);
    }
  }

  @override
  void reset() {
    super.reset();
    health = maxHealth;
    isShielded = false;
    roll = 0;
    targetRoll = 0;
  }
}
