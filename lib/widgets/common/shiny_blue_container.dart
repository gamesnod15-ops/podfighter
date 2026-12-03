import 'package:flutter/material.dart';

class ShinyBlueContainer extends StatelessWidget {
  final double width;
  final double height;
  final Widget? child;
  final BorderRadiusGeometry borderRadius;
  const ShinyBlueContainer({
    super.key,
    required this.width,
    required this.height,
    this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(5)),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: borderRadius,
        border: Border.all(color: Colors.blue.shade200, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.blueAccent.withValues(alpha: 0.18),
            blurRadius: 8,
            spreadRadius: 2,
            offset: const Offset(0, 2),
          ),
        ],
        gradient: LinearGradient(
          colors: [
            Colors.blue.shade400.withValues(alpha: 0.38),
            Colors.cyanAccent.shade100.withValues(alpha: 0.10),
            Colors.blue.shade900.withValues(alpha: 0.12),
          ],
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
        ),
      ),
      child: child,
    );
  }
}
