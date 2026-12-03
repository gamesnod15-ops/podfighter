import 'package:flutter/material.dart';

/// ParallaxBackground
/// - Uses `level-1-bg.png` as the distant background
/// - Renders two fog layers using assets/fog-*.png
/// - Accepts a normalized `cameraX` in [0..1] (0 left, 0.5 center, 1 right)
class ParallaxBackground extends StatelessWidget {
  final double cameraX; // normalized 0..1
  const ParallaxBackground({super.key, required this.cameraX});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    // Compute offset relative to center
    final cx = (cameraX - 0.5);
    // max shifts in px for each layer (tweak as needed)
    final backShift = cx * size.width * 0.04; // subtle
    final midShift = cx * size.width * 0.09; // medium (fog far)
    final nearShift = cx * size.width * 0.18; // near fog

    return SizedBox.expand(
      child: Stack(
        children: [
          // Solid dark navy background behind everything
          Positioned.fill(
            child: Container(
              color: const Color.fromARGB(255, 0, 20, 29), // dark navy
            ),
          ),
          // Distant background (simple cover)
          Positioned.fill(
            child: Transform.translate(
              offset: Offset(backShift, 0),
              child: Image.asset(
                'assets/images/level-bg/level-1-bg.png',
                opacity: AlwaysStoppedAnimation(0.5), // slightly faded
                width: size.width,
                height: size.height,
                fit: BoxFit.cover, // slightly faded
              ),
            ),
          ),

          // Mid fog layer (original full cover)
          Positioned.fill(
            child: IgnorePointer(
              child: Transform.translate(
                offset: Offset(midShift, 0),
                child: Opacity(
                  opacity: 0.5,
                  child: Image.asset(
                    'assets/images/effects/fog.png',
                    height: size.height,
                  ),
                ),
              ),
            ),
          ),

          // Near fog layer (original full cover)
          Positioned.fill(
            child: IgnorePointer(
              child: Transform.translate(
                offset: Offset(nearShift, 0),
                child: Opacity(
                  opacity: 0.5,
                  child: Image.asset(
                    'assets/images/effects/fog-3.png',
                    height: size.height,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
