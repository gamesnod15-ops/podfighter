import 'package:flutter/material.dart';
import '../base/game_entity.dart';

/// Bullet projectile fired by pod
class BulletEntity extends GameEntity {
  int damage;
  double lifetime;
  double age = 0.0;
  bool fromLeftBarrel;

  BulletEntity({
    required super.x,
    required super.y,
    required super.velocityY,
    this.damage = 1,
    this.lifetime = 5.0,
    this.fromLeftBarrel = false,
  }) : super(
         velocityX: 0.0,
         width: 0.008,
         height: 0.02,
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

  @override
  void render(Canvas canvas, Size screenSize) {
    final paint = Paint()
      ..color = Colors.yellow.withValues(alpha: 1.0 - age / lifetime);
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
  }
}
