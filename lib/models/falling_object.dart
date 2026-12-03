class FallingObject {
  String assetPath;
  double xPosition;
  double yPosition;
  double fallSpeed;
  int hitPoints;
  int maxHitPoints;
  double rotation;
  double rotationSpeed;

  FallingObject({
    required this.assetPath,
    required this.xPosition,
    required this.yPosition,
    this.fallSpeed = 0.004,
    this.hitPoints = 1,
    this.maxHitPoints = 1,
    this.rotation = 0.0,
    this.rotationSpeed = 0.0,
  });
}
