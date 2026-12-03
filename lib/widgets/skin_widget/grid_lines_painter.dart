import 'package:flutter/material.dart';

class GridLinesPainter extends CustomPainter {
  final int crossAxisCount;
  final double crossAxisSpacing;
  final double mainAxisSpacing;
  final double childAspectRatio;

  const GridLinesPainter({
    this.crossAxisCount = 0,
    this.crossAxisSpacing = 0,
    this.mainAxisSpacing = 0,
    this.childAspectRatio = 0,
  });

  /// Ortada parlak, kenarlarda sönen gradient çizgi (ışık huzmesi efekti)
  void _drawGlowLine({
    required Canvas canvas,
    required Offset from,
    required Offset to,
    required bool isHorizontal,
    required double totalLength,
    Color baseColor = Colors.white,
    double peakOpacity = 0.35,
    double strokeWidth = 1.2,
  }) {
    final paint = Paint()..strokeWidth = strokeWidth;

    if (isHorizontal) {
      paint.shader = LinearGradient(
        colors: [
          baseColor.withValues(alpha: 0.0),
          baseColor.withValues(alpha: peakOpacity),
          baseColor.withValues(alpha: peakOpacity * 1.4),
          baseColor.withValues(alpha: peakOpacity),
          baseColor.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.2, 0.5, 0.8, 1.0],
      ).createShader(Rect.fromPoints(from, to));
    } else {
      paint.shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          baseColor.withValues(alpha: 0.0),
          baseColor.withValues(alpha: peakOpacity),
          baseColor.withValues(alpha: peakOpacity),
          baseColor.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.25, 0.75, 1.0],
      ).createShader(Rect.fromPoints(from, to));
    }

    canvas.drawLine(from, to, paint);
  }

  /// Noktalı parlak çizgi: eşit aralıklı küçük ışık parçacıkları
  void _drawDottedGlowLine({
    required Canvas canvas,
    required Offset from,
    required Offset to,
    required bool isHorizontal,
    Color baseColor = Colors.cyanAccent,
    double dotRadius = 1.0,
    double spacing = 12.0,
    double opacity = 0.18,
  }) {
    final totalLen = isHorizontal ? (to.dx - from.dx) : (to.dy - from.dy);
    int count = (totalLen / spacing).floor();
    for (int i = 0; i <= count; i++) {
      final t = i / count;
      final offset = Offset(
        from.dx + (to.dx - from.dx) * t,
        from.dy + (to.dy - from.dy) * t,
      );
      // Ortaya yakın noktalar daha parlak
      final distFromCenter = (t - 0.5).abs() * 2; // 0 (orta) → 1 (kenar)
      final dotOpacity = opacity * (1.0 - distFromCenter * 0.7);
      canvas.drawCircle(
        offset,
        dotRadius,
        Paint()
          ..color = baseColor.withValues(alpha: dotOpacity)
          ..style = PaintingStyle.fill,
      );
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    // --- Dikey çizgiler ---
    for (int i = 1; i < crossAxisCount; i++) {
      final dx = size.width * i / crossAxisCount;
      _drawGlowLine(
        canvas: canvas,
        from: Offset(dx, 0),
        to: Offset(dx, size.height),
        isHorizontal: false,
        totalLength: size.height,
        baseColor: Colors.cyanAccent,
        peakOpacity: 0.18,
        strokeWidth: 1.0,
      );
    }

    // --- Yatay çizgiler ---
    if (crossAxisCount == 0 || childAspectRatio == 0) return;

    final totalSpacing = crossAxisSpacing * (crossAxisCount - 1);
    final cellWidth = (size.width - totalSpacing) / crossAxisCount;
    final cellHeight = cellWidth / childAspectRatio;
    final rowPitch = cellHeight + mainAxisSpacing;

    double dy = rowPitch;
    while (dy < size.height) {
      // Ana gradient çizgi
      _drawGlowLine(
        canvas: canvas,
        from: Offset(0, dy),
        to: Offset(size.width, dy),
        isHorizontal: true,
        totalLength: size.width,
        baseColor: Colors.white,
        peakOpacity: 0.30,
        strokeWidth: 1.2,
      );
      // Üstüne hafif cyan noktalı overlay
      _drawDottedGlowLine(
        canvas: canvas,
        from: Offset(0, dy),
        to: Offset(size.width, dy),
        isHorizontal: true,
        baseColor: Colors.cyanAccent,
        dotRadius: 0.9,
        spacing: 14.0,
        opacity: 0.22,
      );
      dy += rowPitch;
    }
  }

  @override
  bool shouldRepaint(covariant GridLinesPainter oldDelegate) {
    return oldDelegate.crossAxisCount != crossAxisCount ||
        oldDelegate.crossAxisSpacing != crossAxisSpacing ||
        oldDelegate.mainAxisSpacing != mainAxisSpacing ||
        oldDelegate.childAspectRatio != childAspectRatio;
  }
}
