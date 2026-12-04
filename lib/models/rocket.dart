/// Homing rocket. Positions are normalized screen coordinates (0..1);
/// [angle] is the heading in radians (0 = straight up, positive = right).
class Rocket {
  double xPosition;
  double yPosition;

  /// Fallback detonation height when there is nothing to chase.
  final double targetY;

  /// Speed in logical pixels per frame (grows while the motor burns).
  double speed;
  double angle;

  /// Frames since launch.
  int age = 0;

  /// Random phase for the small weave in the flight path.
  final double wobblePhase;

  Rocket({
    required this.xPosition,
    required this.yPosition,
    required this.targetY,
    this.speed = 3.0,
    this.angle = 0.0,
    this.wobblePhase = 0.0,
  });
}
