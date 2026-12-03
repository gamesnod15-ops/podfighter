import 'package:flutter/material.dart';
import 'dart:math' as math;

class MeteorConfig {
  final String asset;
  final int index;
  final Duration duration;
  MeteorConfig(this.asset, this.index, this.duration);
}

class MeteorLayer extends StatefulWidget {
  const MeteorLayer({super.key, required List<MeteorConfig> configs});

  @override
  State<MeteorLayer> createState() => _MeteorLayerState();
}

class _MeteorLayerState extends State<MeteorLayer>
    with TickerProviderStateMixin {
  late List<MeteorConfig> configs;
  AnimationController? controller;
  int currentMeteor = 0;

  @override
  void initState() {
    super.initState();
    configs = [
      MeteorConfig(
        'assets/images/menu-design/rock-slide-1.png',
        0,
        Duration(milliseconds: 14000),
      ),
      MeteorConfig(
        'assets/images/menu-design/rock-slide-2.png',
        1,
        Duration(milliseconds: 14500),
      ),
      MeteorConfig(
        'assets/images/menu-design/rock-slide-3.png',
        2,
        Duration(milliseconds: 15000),
      ),
      MeteorConfig(
        'assets/images/menu-design/ship-slide-4.png',
        3,
        Duration(milliseconds: 17000),
      ),
    ];
    startMeteorAnimation(0);
  }

  void startMeteorAnimation(int index) {
    controller?.dispose();
    controller = AnimationController(
      vsync: this,
      duration: configs[index].duration,
    );
    controller!.addListener(() {
      setState(() {});
    });
    controller!.addStatusListener((status) {
      if (status == AnimationStatus.completed && index < configs.length - 1) {
        startMeteorAnimation(index + 1);
        currentMeteor = index + 1;
      }
    });
    currentMeteor = index;
    controller!.forward();
  }

  @override
  void dispose() {
    controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final height = MediaQuery.of(context).size.height;
    if (controller == null) return SizedBox.shrink();
    final progress = controller!.value;
    if (progress >= 1.0) return SizedBox.shrink();
    final config = configs[currentMeteor];
    final meteorWidth = (config.asset.contains('ship-slide-4.png'))
        ? 320.0
        : (160 + 20 * config.index).toDouble();
    final meteorHeight = (config.asset.contains('ship-slide-4.png'))
        ? 320.0
        : (160 + 20 * config.index).toDouble();
    double startY;
    if (config.asset.contains('ship-slide-4.png')) {
      startY = height * 0.10;
    } else {
      startY = height * (0.22 + 0.08 * config.index);
    }
    final x = width + meteorWidth - progress * (width + meteorWidth * 2);
    final y = startY;
    final angle = progress * 2 * math.pi;
    return Positioned(
      left: x,
      top: y,
      child: Transform.rotate(
        angle: angle,
        child: Image.asset(
          config.asset,
          width: meteorWidth,
          height: meteorHeight,
          fit: BoxFit.contain,
        ),
      ),
    );
  }
}
