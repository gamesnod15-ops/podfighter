import 'package:flutter/material.dart';

/// Progress display HUD widget
class ProgressDisplay extends StatelessWidget {
  final double reach;
  final double goal;
  final int level;

  const ProgressDisplay({
    required this.reach,
    required this.goal,
    required this.level,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final progress = (reach / goal).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(10),
      child: Column(
        children: [
          Text('Level $level', style: const TextStyle(color: Colors.cyan)),
          LinearProgressIndicator(
            value: progress,
            minHeight: 10,
            backgroundColor: Colors.grey,
            valueColor: const AlwaysStoppedAnimation<Color>(Colors.cyan),
          ),
          Text(
            '${reach.toStringAsFixed(0)} m / ${goal.toStringAsFixed(0)} m',
            style: const TextStyle(color: Colors.cyan, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
