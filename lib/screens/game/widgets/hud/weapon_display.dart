import 'package:flutter/material.dart';

/// Weapon display HUD widget
class WeaponDisplay extends StatelessWidget {
  final int bulletLevel;
  final int rocketLevel;
  final int bulletReady;
  final int rocketReady;

  const WeaponDisplay({
    required this.bulletLevel,
    required this.rocketLevel,
    required this.bulletReady,
    required this.rocketReady,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Mermi: Level $bulletLevel (${bulletReady}x)',
            style: const TextStyle(color: Colors.yellow),
          ),
          Text(
            'Roket: Level $rocketLevel (${rocketReady}x)',
            style: const TextStyle(color: Colors.red),
          ),
        ],
      ),
    );
  }
}
