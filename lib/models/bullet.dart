class Bullet {
  double xPosition;
  double yPosition;
  final double speed;
  final String type; // laser1-4 (ana silah), green, red, purple, orange (kart)
  final int damage;
  final bool isCrit;
  final double lengthScale; // her lazerin boyu biraz farklı

  Bullet({
    required this.xPosition,
    required this.yPosition,
    this.speed = 0.021, // Mermi hizi (lazer)
    this.type = 'blue',
    this.damage = 1,
    this.isCrit = false,
    this.lengthScale = 1.0,
  });
}
