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

  /// Varsayılan savaş gemisi görünümü. Motor alevleri VFX katmanında
  /// çizilir; kalkan aktifken mavi kalkanlı gemi görseli gösterilir.
  final bool warship;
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
    this.warship = false,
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

  static const double warshipWidth = PodWidgetWarship.width;

  Widget _buildWarship() {
    return SizedBox(
      width: 64,
      height: 128,
      child: OverflowBox(
        maxWidth: warshipWidth,
        child: Transform.rotate(
          angle: widget.roll,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Image.asset(
                'assets/images/ship/warship.png',
                width: warshipWidth,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.medium,
              ),
              AnimatedOpacity(
                duration: const Duration(milliseconds: 220),
                opacity: widget.shieldVisible ? 1.0 : 0.0,
                child: Image.asset(
                  'assets/images/ship/warship-shield.png',
                  width: warshipWidth,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.medium,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.warship) return _buildWarship();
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

/// Layout constants of the default warship sprite.
class PodWidgetWarship {
  PodWidgetWarship._();

  /// On-screen width of the warship sprite (logical px).
  static const double width = 86;
}
