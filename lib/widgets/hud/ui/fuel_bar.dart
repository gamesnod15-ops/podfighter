import 'package:flutter/material.dart';
import 'dart:math' as math;

import 'package:pod_fighter/widgets/skin_widget/shield_widget.dart';

class FuelBar extends StatefulWidget {
  final double fuelPercent; // 0.0 - 1.0
  final ShieldController? shieldController;
  final bool horizontal;
  const FuelBar({
    super.key,
    required this.fuelPercent,
    this.shieldController,
    this.horizontal = false,
  });

  @override
  State<FuelBar> createState() => _FuelBarState();
}

class _FuelBarState extends State<FuelBar> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.horizontal) {
      return Row(
        children: [
          Icon(Icons.local_gas_station, color: Colors.blue.shade300, size: 18),
          const SizedBox(width: 6),
          Expanded(
            child: Container(
              height: 10,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(5),
                border: Border.all(color: Colors.blue.shade200, width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.blueAccent.withValues(alpha: 0.15),
                    blurRadius: 6,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: CustomPaint(
                      painter: _FuelLiquidPainterH(
                        widget.fuelPercent,
                        _controller.value,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      );
    }

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Shield icon above fuel icon
        if (widget.shieldController != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 2.0),
            child: ShieldWidget(controller: widget.shieldController!, size: 32),
          ),
        const SizedBox(height: 3),

        Icon(Icons.local_gas_station, color: Colors.blue.shade300, size: 32),
        const SizedBox(height: 8),
        Container(
          width: 24,
          height: 160,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(5),
            border: Border.all(color: Colors.blue.shade200, width: 2),
            boxShadow: [
              BoxShadow(
                color: Colors.blueAccent.withValues(alpha: 0.18),
                blurRadius: 8,
                spreadRadius: 2,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              return CustomPaint(
                size: const Size(24, 160),
                painter: _FuelLiquidPainter(
                  widget.fuelPercent,
                  _controller.value,
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _FuelLiquidPainter extends CustomPainter {
  final double fuelPercent;
  final double wavePhase;
  _FuelLiquidPainter(this.fuelPercent, this.wavePhase);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader = LinearGradient(
        colors: [Colors.blue.shade400, Colors.cyanAccent.shade100],
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);

    final double liquidHeight = size.height * fuelPercent;
    final double baseY = size.height - liquidHeight;
    final int waveCount = 2;
    final double waveHeight = 6 + 8 * (1 - fuelPercent);
    final double waveLength = size.width / waveCount;

    final path = Path();
    path.moveTo(0, size.height);
    path.lineTo(0, baseY);
    for (double x = 0; x <= size.width; x += 1) {
      final y =
          baseY +
          waveHeight *
              (0.5 +
                  0.5 *
                      (fuelPercent > 0.05
                          ? math.sin((x / waveLength + wavePhase) * 2 * 3.1415)
                          : 0));
      path.lineTo(x, y);
    }
    path.lineTo(size.width, size.height);
    path.close();
    canvas.drawPath(path, paint);

    // Highlight/shine
    if (fuelPercent > 0.05) {
      final shinePaint = Paint()
        ..shader = LinearGradient(
          colors: [Colors.white.withValues(alpha: 0.18), Colors.transparent],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
      final shinePath = Path();
      shinePath.moveTo(size.width * 0.15, baseY + 8);
      shinePath.quadraticBezierTo(
        size.width * 0.5,
        baseY - 10,
        size.width * 0.85,
        baseY + 8,
      );
      shinePath.lineTo(size.width * 0.85, baseY + 18);
      shinePath.lineTo(size.width * 0.15, baseY + 18);
      shinePath.close();
      canvas.drawPath(shinePath, shinePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _FuelLiquidPainter oldDelegate) {
    return oldDelegate.fuelPercent != fuelPercent ||
        oldDelegate.wavePhase != wavePhase;
  }
}

class _FuelLiquidPainterH extends CustomPainter {
  final double fuelPercent;
  final double wavePhase;
  _FuelLiquidPainterH(this.fuelPercent, this.wavePhase);

  @override
  void paint(Canvas canvas, Size size) {
    if (fuelPercent <= 0) return;

    final double fillWidth = size.width * fuelPercent;

    final paint = Paint()
      ..shader = LinearGradient(
        colors: [Colors.blue.shade600, Colors.cyanAccent.shade100],
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
      ).createShader(Rect.fromLTWH(0, 0, fillWidth, size.height))
      ..style = PaintingStyle.fill;

    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, fillWidth, size.height),
      const Radius.circular(4),
    );
    canvas.drawRRect(rrect, paint);

    // Pulsing shine
    final shimmerAlpha = 0.15 + 0.12 * math.sin(wavePhase * 2 * math.pi);
    final shinePaint = Paint()
      ..color = Colors.white.withValues(alpha: shimmerAlpha);
    final shineRRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, fillWidth, size.height * 0.45),
      const Radius.circular(4),
    );
    canvas.drawRRect(shineRRect, shinePaint);
  }

  @override
  bool shouldRepaint(covariant _FuelLiquidPainterH oldDelegate) {
    return oldDelegate.fuelPercent != fuelPercent ||
        oldDelegate.wavePhase != wavePhase;
  }
}
