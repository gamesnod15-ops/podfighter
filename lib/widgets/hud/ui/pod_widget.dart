import 'package:flutter/material.dart';
import 'package:pod_fighter/services/performance/performance_service.dart';

class PodWidget extends StatefulWidget {
  final double positionX;
  final double roll;
  final bool engineOn;
  final String? shieldAsset;
  final bool shieldVisible;
  final double shieldScale;
  final double shieldOpacity;
  final String?
  skinAsset; // Aktif pod skin görseli (null ise varsayılan kullanılır)
  // ...mıknatıs kaldırıldı...

  const PodWidget({
    super.key,
    required this.positionX,
    this.roll = 0.0,
    this.engineOn = true,
    this.shieldAsset,
    this.shieldVisible = false,
    this.shieldScale = 1.0,
    this.shieldOpacity = 0.9,
    this.skinAsset,
    // ...mıknatıs kaldırıldı...
  });

  @override
  State<PodWidget> createState() => _PodWidgetState();
}

class _PodWidgetState extends State<PodWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
    PerformanceService().startRecording();
  }

  @override
  void dispose() {
    _controller.dispose();
    PerformanceService().stopRecording();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        // ...mıknatıs kaldırıldı...
        // Pod, kalkan ve (varsa) fuel üst üste hizalı şekilde
        SizedBox(
          width: 64,
          height: 128,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (widget.engineOn)
                Positioned(
                  bottom: 12, // Move the effect further below the pod
                  left: 0,
                  right: 0,
                  child: Image.asset(
                    'assets/images/effects/gasfire.gif',
                    height: 24,
                    width: 12,
                    fit: BoxFit.contain,
                  ),
                ),
              SizedBox(
                width: 64,
                height: 128,
                child: Center(
                  child: Transform.rotate(
                    angle: widget.roll,
                    child: Image.asset(
                      widget.skinAsset ?? 'assets/images/pod.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
              // Shield gösterimi - sadece aktif olduğunda göster
              if (widget.shieldAsset != null && widget.shieldVisible)
                Opacity(
                  opacity: widget.shieldOpacity,
                  child: Image.asset(
                    widget.shieldAsset!,
                    width: 82,
                    height: 138,
                    fit: BoxFit.contain,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
