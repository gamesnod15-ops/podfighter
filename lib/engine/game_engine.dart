import 'package:flutter/material.dart';
import '../entities/player/pod_entity.dart';
import '../entities/projectiles/bullet_entity.dart';
import '../entities/projectiles/rocket_entity.dart';
import '../entities/enemies/enemy_entity.dart';

/// Main game engine managing all game logic, updates, and rendering
class GameEngine {
  // Player
  late PodEntity player;

  // Game objects
  final List<BulletEntity> bullets = [];
  final List<RocketEntity> rockets = [];
  final List<EnemyEntity> enemies = [];

  // Game state
  double gameTime = 0.0;
  double reach = 0.0;
  bool isPaused = false;
  bool isGameOver = false;

  // Weapon system
  int weaponLevel = 0;
  int rocketLevel = 0;
  double bulletFireRate = 0.1; // seconds
  double rocketFireRate = 2.0; // seconds
  double bulletFireTimer = 0.0;
  double rocketFireTimer = 0.0;

  // Physics
  double gravity = 0.2;
  double podMoveSpeed = 0.5;

  GameEngine() {
    _initialize();
  }

  void _initialize() {
    player = PodEntity(x: 0.45, y: 0.85, maxHealth: 3);
  }

  /// Main update loop - call this every frame with deltaTime
  void update(double deltaTime) {
    if (isPaused || isGameOver) return;

    gameTime += deltaTime;
    reach += deltaTime * 100; // Increase reach over time

    // Update player
    player.update(deltaTime);

    // Update bullets
    for (var bullet in bullets) {
      if (bullet.isActive) {
        bullet.update(deltaTime);
      }
    }
    bullets.removeWhere((b) => !b.isActive);

    // Update rockets
    for (var rocket in rockets) {
      if (rocket.isActive) {
        rocket.update(deltaTime);
      }
    }
    rockets.removeWhere((r) => !r.isActive);

    // Update enemies
    for (var enemy in enemies) {
      if (enemy.isActive) {
        enemy.update(deltaTime);
      }
    }
    enemies.removeWhere((e) => !e.isActive);

    // Weapon timers
    bulletFireTimer += deltaTime;
    rocketFireTimer += deltaTime;

    // Collision detection
    _checkCollisions();

    // Check game over
    if (player.isDead) {
      isGameOver = true;
    }
  }

  void _checkCollisions() {
    // Bullets vs enemies
    for (var bullet in bullets) {
      if (!bullet.isActive) continue;
      for (var enemy in enemies) {
        if (!enemy.isActive) continue;
        if (bullet.collidesWith(enemy)) {
          enemy.takeDamage(bullet.damage);
          bullet.deactivate();
          break;
        }
      }
    }

    // Rockets vs enemies
    for (var rocket in rockets) {
      if (!rocket.isActive) continue;
      for (var enemy in enemies) {
        if (!enemy.isActive) continue;
        if (rocket.collidesWith(enemy)) {
          rocket.explode();
          enemy.takeDamage(rocket.damage);
          break;
        }
      }
    }

    // Enemies vs player
    for (var enemy in enemies) {
      if (!enemy.isActive) continue;
      if (enemy.collidesWith(player)) {
        player.takeDamage(enemy.damage);
        enemy.deactivate();
      }
    }
  }

  /// Fire bullet from pod
  void fireBullet() {
    if (weaponLevel < 1) return;
    if (bulletFireTimer < bulletFireRate) return;

    bulletFireTimer = 0.0;

    // Fire from left barrel
    bullets.add(
      BulletEntity(
        x: player.x - 0.02,
        y: player.y - 0.05,
        velocityY: -1.0,
        damage: 1,
        fromLeftBarrel: true,
      ),
    );

    // Fire from right barrel
    bullets.add(
      BulletEntity(
        x: player.x + 0.02,
        y: player.y - 0.05,
        velocityY: -1.0,
        damage: 1,
        fromLeftBarrel: false,
      ),
    );
  }

  /// Fire rocket from pod
  void fireRocket() {
    if (rocketLevel < 1) return;
    if (rocketFireTimer < rocketFireRate) return;

    rocketFireTimer = 0.0;

    rockets.add(
      RocketEntity(
        x: player.x - 0.005,
        y: player.y - 0.05,
        velocityY: -1.5,
        damage: 5,
      ),
    );
  }

  /// Move pod on X axis (0-1 = left to right)
  void movePodToX(double targetX) {
    final clampedX = targetX.clamp(0.0, 1.0 - player.width);
    final diff = clampedX - player.x;

    if (diff.abs() < 0.01) {
      player.x = clampedX;
    } else {
      player.velocityX = diff.sign * podMoveSpeed;
    }
  }

  /// Rotate pod (for visual tilt)
  void rotatePod(double angle) {
    player.setRotation(angle);
  }

  /// Activate shield on pod
  void activateShield() {
    player.activateShield();
  }

  /// Add enemy to game
  void addEnemy(EnemyEntity enemy) {
    enemies.add(enemy);
  }

  /// Spawn random enemy
  void spawnRandomEnemy() {
    // Will be implemented with specific enemy types
  }

  /// Reset game
  void reset() {
    gameTime = 0.0;
    reach = 0.0;
    isPaused = false;
    isGameOver = false;
    bulletFireTimer = 0.0;
    rocketFireTimer = 0.0;

    player.reset();
    bullets.clear();
    rockets.clear();
    enemies.clear();
  }

  /// Pause/resume game
  void setPaused(bool paused) {
    isPaused = paused;
  }

  /// Render all game entities on canvas
  void render(Canvas canvas, Size screenSize) {
    // Draw background
    canvas.drawRect(
      Rect.fromLTWH(0, 0, screenSize.width, screenSize.height),
      Paint()..color = Colors.black87,
    );

    // Render enemies
    for (var enemy in enemies) {
      enemy.render(canvas, screenSize);
    }

    // Render projectiles
    for (var bullet in bullets) {
      bullet.render(canvas, screenSize);
    }

    for (var rocket in rockets) {
      rocket.render(canvas, screenSize);
    }

    // Render player
    player.render(canvas, screenSize);
  }
}
