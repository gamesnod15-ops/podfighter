import 'package:flutter/material.dart';
import 'package:pod_fighter/widgets/skin_widget/shield_widget.dart';
import 'package:pod_fighter/widgets/common/shiny_blue_container.dart';

class LevelHeader extends StatelessWidget {
  final int coins;
  final int reach;
  final GlobalKey? coinKey;
  final VoidCallback? onExit;
  final ShieldController? shieldController;

  const LevelHeader({
    super.key,
    required this.coins,
    required this.reach,
    this.coinKey,
    this.onExit,
    this.shieldController,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(15.0, 15.0, 15.0, 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ShinyBlueContainer(
            width: 60,
            height: 32,
            borderRadius: BorderRadius.circular(5),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image(
                  key: coinKey,
                  image: const AssetImage('assets/images/coin.png'),
                  width: 13,
                  height: 13,
                ),
                const SizedBox(width: 5),
                Text(
                  '$coins',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 7),
          ShinyBlueContainer(
            width: 80,
            height: 32,
            borderRadius: BorderRadius.circular(5),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.gas_meter, color: Colors.white, size: 16),
                const SizedBox(width: 3),
                Text(
                  '$reach km',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          // Exit button: icon only, no background
          // Exit button with blue shadow, gradient, and shine
          Stack(
            alignment: Alignment.center,
            children: [
              // Shadow
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.blueAccent.withValues(alpha: 0.18),
                      blurRadius: 15,
                      spreadRadius: 2,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
              ),
              // Icon with gradient
              IconButton(
                alignment: Alignment.centerRight,
                padding: EdgeInsets.zero,
                icon: ShaderMask(
                  shaderCallback: (Rect bounds) {
                    return LinearGradient(
                      colors: [
                        Colors.blue.shade400.withValues(alpha: 0.88),
                        Colors.cyanAccent.shade100.withValues(alpha: 0.70),
                        Colors.blue.shade900.withValues(alpha: 0.72),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ).createShader(bounds);
                  },
                  blendMode: BlendMode.srcIn,
                  child: Image.asset(
                    'assets/images/icons/exit-ic.png',
                    width: 28,
                    height: 28,
                    color: Colors.white,
                  ),
                ),

                onPressed: onExit ?? () => Navigator.pop(context),
              ),
              // Shine overlay
              Positioned(
                top: 8,
                left: 12,
                right: 12,
                child: Container(
                  height: 8,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    gradient: LinearGradient(
                      colors: [
                        Colors.white.withValues(alpha: 0.32),
                        Colors.white.withValues(alpha: 0.0),
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
