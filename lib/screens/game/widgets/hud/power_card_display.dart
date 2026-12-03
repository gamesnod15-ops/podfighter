import 'package:flutter/material.dart';

/// Power card display HUD widget
class PowerCardDisplay extends StatelessWidget {
  final List<String> activePowers;

  const PowerCardDisplay({required this.activePowers, super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      child: Column(
        children: [
          const Text('Aktif Kartlar:', style: TextStyle(color: Colors.cyan)),
          ...activePowers.map(
            (power) =>
                Text(power, style: const TextStyle(color: Colors.lightGreen)),
          ),
        ],
      ),
    );
  }
}
