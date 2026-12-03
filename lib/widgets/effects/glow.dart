import 'dart:ui';

import 'package:flutter/material.dart';

/// Wraps a child and shows a subtle glow behind it. Use with low blur radius
/// for mobile performance.
class Glow extends StatefulWidget {
  final Widget child;
  final Color color;
  final double blur;
  final Duration duration;

  const Glow({
    super.key,
    required this.child,
    this.color = Colors.cyanAccent,
    this.blur = 6.0,
    this.duration = const Duration(milliseconds: 350),
  });

  @override
  State<Glow> createState() => _GlowState();
}

class _GlowState extends State<Glow> with SingleTickerProviderStateMixin {
  late final AnimationController _ctl;
  late final Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctl = AnimationController(vsync: this, duration: widget.duration);
    _anim = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _ctl, curve: Curves.easeOut));
  }

  /// Trigger a short glow pulse
  void pulse() {
    _ctl.forward(from: 0.0);
  }

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (context, child) {
        final intensity = _anim.value;
        return Stack(
          alignment: Alignment.center,
          children: [
            Opacity(
              opacity: 0.25 * intensity,
              child: ImageFiltered(
                imageFilter: ImageFilter.blur(
                  sigmaX: widget.blur * intensity,
                  sigmaY: widget.blur * intensity,
                ),
                child: Container(
                  width: double.infinity,
                  height: double.infinity,
                  color: widget.color,
                ),
              ),
            ),
            widget.child,
          ],
        );
      },
    );
  }
}
