class FloatingText {
  final double x;
  final double y;
  final String text;
  bool visible = true;
  final int id;
  final bool isCrit;

  FloatingText({
    required this.x,
    required this.y,
    required this.text,
    required this.id,
    this.isCrit = false,
  });
}
