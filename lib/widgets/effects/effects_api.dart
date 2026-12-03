import 'dart:async';
import 'package:flutter/material.dart';
import 'particle_burst.dart';
import 'coin_fly.dart';
import 'glow.dart';
import 'shatter.dart';

/// Lightweight API to spawn effects via Overlay so integration is non-invasive
/// and easy to remove by deleting calls.

/// Spawn a particle burst at global screen [position]. Returns a Future that
/// completes when the effect finishes. Use sparingly for performance.
Future<void> spawnParticleBurstOverlay(
  BuildContext context, {
  required Offset position,
  int count = 16,
  Color color = Colors.amber,
  Duration duration = const Duration(milliseconds: 700),
}) async {
  final overlay = Overlay.of(context);

  final completer = Completer<void>();
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (ctx) {
      return Positioned.fill(
        child: IgnorePointer(
          child: Stack(
            children: [
              ParticleBurst(
                position: position,
                count: count,
                color: color,
                duration: duration,
                onComplete: () {
                  if (!completer.isCompleted) completer.complete();
                },
              ),
            ],
          ),
        ),
      );
    },
  );

  overlay.insert(entry);
  await completer.future;
  entry.remove();
}

/// Spawn a glow overlay centered at [position] for a short pulse.
Future<void> spawnGlowOverlay(
  BuildContext context, {
  required Offset position,
  Color color = Colors.cyanAccent,
  double blur = 6.0,
  Duration duration = const Duration(milliseconds: 350),
}) async {
  final overlay = Overlay.of(context);

  final completer = Completer<void>();
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (ctx) {
      return Positioned(
        left: position.dx - 40,
        top: position.dy - 40,
        width: 80,
        height: 80,
        child: IgnorePointer(
          child: Glow(
            color: color,
            blur: blur,
            duration: duration,
            child: Center(child: SizedBox.shrink()),
          ),
        ),
      );
    },
  );

  overlay.insert(entry);
  // Wait the duration then remove
  await Future.delayed(duration + const Duration(milliseconds: 50));
  entry.remove();
  if (!completer.isCompleted) completer.complete();
}

/// Spawn a flying child from [source] to the widget referenced by [targetKey].
/// Wrapper around spawnCoinFly in coin_fly.dart for convenience.
Future<void> spawnFlyToTarget(
  BuildContext context, {
  required Offset source,
  required GlobalKey targetKey,
  required Widget child,
  Duration duration = const Duration(milliseconds: 700),
}) {
  return spawnCoinFly(
    context,
    source: source,
    targetKey: targetKey,
    child: child,
    duration: duration,
  );
}

/// Spawn a shatter/debris overlay at [position]. Useful for rock break effects.
Future<void> spawnShatterOverlay(
  BuildContext context, {
  required Offset position,
  int count = 12,
  Duration duration = const Duration(milliseconds: 800),
  List<Color> colors = const [
    Color(0xFF9E9E9E),
    Color(0xFFBDBDBD),
    Color(0xFF8D8D8D),
  ],
}) async {
  final overlay = Overlay.of(context);
  final completer = Completer<void>();
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (ctx) {
      return Positioned.fill(
        child: IgnorePointer(
          child: Stack(
            children: [
              ShatterEffect(
                position: position,
                count: count,
                duration: duration,
                colors: colors,
                onComplete: () {
                  if (!completer.isCompleted) completer.complete();
                },
              ),
            ],
          ),
        ),
      );
    },
  );

  overlay.insert(entry);
  await completer.future;
  entry.remove();
}
