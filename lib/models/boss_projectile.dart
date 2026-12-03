class BossProjectile {
  double x;
  double y;
  final double dx; // horizontal speed per frame
  final double dy; // vertical speed per frame
  final String type; // 'bomb', 'laser', 'missile'

  BossProjectile({
    required this.x,
    required this.y,
    this.dx = 0.0,
    this.dy = 0.005,
    this.type = 'bomb',
  });
}
