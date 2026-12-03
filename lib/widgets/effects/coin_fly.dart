import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

/// Spawn a flying icon from [source] (global Offset) to the widget referenced
/// by [targetKey] (GlobalKey). Uses an OverlayEntry and removes itself when
/// the animation completes.
Future<void> spawnCoinFly(
  BuildContext context, {
  required Offset source,
  required GlobalKey targetKey,
  required Widget child,
  Duration duration = const Duration(milliseconds: 700),
}) async {
  final overlay = Overlay.of(context);

  RenderBox? targetBox;
  try {
    targetBox = targetKey.currentContext?.findRenderObject() as RenderBox?;
  } catch (_) {}

  final target = targetBox?.localToGlobal(Offset.zero) ?? Offset.zero;
  final size = targetBox?.size ?? Size.zero;
  final targetCenter = target + Offset(size.width / 2, size.height / 2);

  final entryCompleter = Completer<void>();
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (ctx) {
      return _CoinFlyOverlay(
        source: source,
        target: targetCenter,
        duration: duration,
        onComplete: () {
          entry.remove();
          if (!entryCompleter.isCompleted) entryCompleter.complete();
        },
        child: child,
      );
    },
  );

  overlay.insert(entry);
  return entryCompleter.future;
}

class _CoinFlyOverlay extends StatefulWidget {
  final Offset source;
  final Offset target;
  final Widget child;
  final Duration duration;
  final VoidCallback onComplete;

  const _CoinFlyOverlay({
    required this.source,
    required this.target,
    required this.child,
    required this.duration,
    required this.onComplete,
  });

  @override
  State<_CoinFlyOverlay> createState() => _CoinFlyOverlayState();
}

class _CoinFlyOverlayState extends State<_CoinFlyOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctl;
  late final Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctl = AnimationController(vsync: this, duration: widget.duration)
      ..addListener(() => setState(() {}))
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed) widget.onComplete();
      });
    _anim = CurvedAnimation(parent: _ctl, curve: Curves.easeInOutCubic);
    _ctl.forward();
  }

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  Offset _bezier(double t, Offset p0, Offset p1, Offset p2) {
    final omt = 1 - t;
    return Offset(
      omt * omt * p0.dx + 2 * omt * t * p1.dx + t * t * p2.dx,
      omt * omt * p0.dy + 2 * omt * t * p1.dy + t * t * p2.dy,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = _anim.value;
    final control = Offset(
      (widget.source.dx + widget.target.dx) / 2,
      min(widget.source.dy, widget.target.dy) - 80,
    );
    final pos = _bezier(t, widget.source, control, widget.target);

    final opacity = (1.0 - t).clamp(0.0, 1.0);

    return Positioned(
      left: pos.dx - 12,
      top: pos.dy - 12,
      child: Opacity(
        opacity: opacity,
        child: Transform.scale(
          scale: 0.8 + 0.4 * (1 - (t - 0.5).abs()),
          child: IgnorePointer(child: widget.child),
        ),
      ),
    );
  }
}
