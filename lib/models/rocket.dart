class Rocket {
  double xPosition;
  double yPosition;
  final double targetY;
  final double speed;

  Rocket({
    required this.xPosition,
    required this.yPosition,
    required this.targetY,
    this.speed = 0.003, // Roket hızı
  });
}
