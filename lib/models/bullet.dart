class Bullet {
  double xPosition;
  double yPosition;
  final double speed;
  final String type; // 'blue', 'green', 'red', 'purple', 'orange'
  final int damage;
  final bool isCrit;

  Bullet({
    required this.xPosition,
    required this.yPosition,
    this.speed = 0.012, // Mermi hizi
    this.type = 'blue',
    this.damage = 1,
    this.isCrit = false,
  });
}
