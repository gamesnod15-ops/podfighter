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
  Object? _podObject;
  final bool _sceneInitialized = false;

  // 🎯 Performance optimization: Dirty flag to avoid redundant updates
  double _lastRoll = 0.0;
  double _lastPositionX = 0.5;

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
  void didUpdateWidget(PodWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_sceneInitialized && _podObject != null) {
      final rollChanged = (widget.roll - _lastRoll).abs() > 0.01;
      final posChanged = (widget.positionX - _lastPositionX).abs() > 0.01;

      if (rollChanged || posChanged) {
        _updatePodTransform();
      }
    }
  }

  void _updatePodTransform() {
    if (_podObject == null) return;

    _lastRoll = widget.roll;
    _lastPositionX = widget.positionX;
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        SizedBox(
          width: 80,
          height: 160,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (widget.engineOn)
                Positioned(
                  bottom: 15, // Move the effect further below the pod
                  left: 0,
                  right: 0,
                  child: Image.asset(
                    'assets/images/effects/gasfire.gif',
                    height: 30,
                    width: 15,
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
