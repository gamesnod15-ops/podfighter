import 'dart:io';
import 'package:image/image.dart' as img;

void main() async {
  final spriteDir = Directory('assets/images/level-assets/bosses/boss-level-1');

  if (!spriteDir.existsSync()) {
    exit(1);
  }

  final pngFiles =
      spriteDir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.toLowerCase().endsWith('.png'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));

  if (pngFiles.isEmpty) {
    exit(1);
  }

  // ── 1. Geçiş: tüm karelerin ortak opak piksel sınırı ────────────────────
  int globalMinX = 999999;
  int globalMinY = 999999;
  int globalMaxX = 0;
  int globalMaxY = 0;

  final List<(File, img.Image)> frames = [];

  for (final file in pngFiles) {
    final bytes = file.readAsBytesSync();
    final image = img.decodePng(bytes);
    if (image == null) {
      continue;
    }

    for (int y = 0; y < image.height; y++) {
      for (int x = 0; x < image.width; x++) {
        final pixel = image.getPixel(x, y);
        if (pixel.a > 8) {
          if (x < globalMinX) globalMinX = x;
          if (y < globalMinY) globalMinY = y;
          if (x > globalMaxX) globalMaxX = x;
          if (y > globalMaxY) globalMaxY = y;
        }
      }
    }
    frames.add((file, image));
  }

  if (globalMaxX <= globalMinX || globalMaxY <= globalMinY) {
    exit(1);
  }

  final cropW = globalMaxX - globalMinX + 1;
  final cropH = globalMaxY - globalMinY + 1;

  // ── 2. Geçiş: aynı sınırla kırp + kaydet ────────────────────────────────
  for (final (file, image) in frames) {
    final cropped = img.copyCrop(
      image,
      x: globalMinX,
      y: globalMinY,
      width: cropW,
      height: cropH,
    );
    final result = img.encodePng(cropped);
    file.writeAsBytesSync(result);
  }
}
