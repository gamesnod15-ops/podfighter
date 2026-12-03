import 'package:flutter/material.dart';

class ActiveEffectsDisplay extends StatelessWidget {
  final double gameTime;
  final double chaosEndTime;
  final double easyModeEndTime;
  final double shieldEndTime;
  final bool isBurning;
  final bool justSaved;
  final double saveShowTime;

  const ActiveEffectsDisplay({
    super.key,
    required this.gameTime,
    required this.chaosEndTime,
    required this.easyModeEndTime,
    required this.shieldEndTime,
    required this.isBurning,
    required this.justSaved,
    required this.saveShowTime,
  });

  @override
  Widget build(BuildContext context) {
    List<String> effects = [];

    // Kolay mod aktif mi?
    if (easyModeEndTime > gameTime) {
      effects.add('Easy Mode');
    }

    // Kalkan aktif mi?
    if (shieldEndTime > gameTime) {
      effects.add('Shield');
    }

    // Yanma durumu
    if (isBurning) {
      effects.add('Burning');
    }

    // Son anda kurtarma
    if (justSaved && gameTime - saveShowTime < 2.0) {
      effects.add('Saved');
    }

    if (effects.isEmpty) {
      return SizedBox.shrink();
    }

    return Text(
      effects.join(' | '),
      style: TextStyle(
        fontSize: 14,
        color: Colors.white,
        fontWeight: FontWeight.w500,
      ),
    );
  }
}
