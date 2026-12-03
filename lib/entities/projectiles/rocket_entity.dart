import 'package:flutter/material.dart';
import '../base/game_entity.dart';

/// Rocket projectile fired by pod
class RocketEntity extends GameEntity {
  int damage;
  double lifetime;
  double age = 0.0;
  double explosionRadius;
  bool hasExploded = false;

  RocketEntity({
    required super.x,
    required super.y,
    required super.velocityY,
    this.damage = 5,
    this.lifetime = 8.0,
    this.explosionRadius = 0.15,
  }) : super(
         velocityX: 0.0,
         width: 0.012,
         height: 0.03,
       );

  @override
  void update(double deltaTime) {
    super.update(deltaTime);
    age += deltaTime;
    if (age >= lifetime) {
      deactivate();
    }
  }

  bool get isExpired => age >= lifetime;

  void explode() {
    hasExploded = true;
    deactivate();
  }

  @override
  void render(Canvas canvas, Size screenSize) {
    final paint = Paint()
      ..color = Colors.red.withValues(alpha: 1.0 - age / lifetime);
    final rect = Rect.fromLTWH(
      x * screenSize.width,
      y * screenSize.height,
      width * screenSize.width,
      height * screenSize.height,
    );
    canvas.drawRect(rect, paint);
  }

  @override
  void reset() {
    super.reset();
    age = 0.0;
    hasExploded = false;
  }
}
