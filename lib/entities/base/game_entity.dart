import 'package:flutter/material.dart';

/// Base class for all game entities (Pod, Enemies, Projectiles, etc.)
abstract class GameEntity {
  double x;
  double y;
  double velocityX;
  double velocityY;
  double width;
  double height;
  bool isActive;

  GameEntity({
    required this.x,
    required this.y,
    this.velocityX = 0.0,
    this.velocityY = 0.0,
    required this.width,
    required this.height,
    this.isActive = true,
  });

  /// Update entity state based on deltaTime (in seconds)
  void update(double deltaTime) {
    x += velocityX * deltaTime;
    y += velocityY * deltaTime;
  }

  /// Render entity on canvas
  void render(Canvas canvas, Size screenSize);

  /// Check if entity is out of bounds
  bool get isOutOfBounds {
    return x < -width || x > 100 || y < -height || y > 100;
  }

  /// Get collision bounds rectangle
  Rect get bounds => Rect.fromLTWH(x, y, width, height);

  /// Check collision with another entity
  bool collidesWith(GameEntity other) {
    return bounds.overlaps(other.bounds);
  }

  /// Deactivate entity
  void deactivate() {
    isActive = false;
  }

  /// Reset entity state
  void reset() {
    isActive = true;
  }
}
