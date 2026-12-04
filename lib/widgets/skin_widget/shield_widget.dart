import 'package:flutter/material.dart';

/// Result of a hit against the energy shield.
enum ShieldAbsorb {
  /// No shield was up: the hit goes through to the ship.
  none,

  /// The shield took the hit and is still standing.
  absorbed,

  /// The shield took the hit and collapsed.
  broken,
}

/// The ship's energy shield. It has its own health: each hit drains it, and
/// it only collapses when the health reaches zero.
class ShieldController {
  /// Full shield health.
  static const double maxHp = 100.0;

  final ValueNotifier<bool> available = ValueNotifier<bool>(false);

  /// Remaining shield health (0..[maxHp]).
  double hp = 0;

  bool get isAvailable => available.value;

  /// Shield health as a fraction (0..1).
  double get fraction => (hp / maxHp).clamp(0.0, 1.0);

  /// Raises a fresh, full-strength shield.
  void grant() {
    hp = maxHp;
    available.value = true;
  }

  /// Applies [damage] to the shield. Returns whether the shield blocked the
  /// hit, and whether it collapsed because of it.
  ShieldAbsorb absorb(double damage) {
    if (!available.value) return ShieldAbsorb.none;
    hp -= damage;
    if (hp <= 0.5) {
      hp = 0;
      available.value = false;
      return ShieldAbsorb.broken;
    }
    return ShieldAbsorb.absorbed;
  }

  /// Returns true if a shield was available and is now consumed.
  bool consume() {
    if (available.value) {
      hp = 0;
      available.value = false;
      return true;
    }
    return false;
  }

  void deactivate() {
    hp = 0;
    available.value = false;
  }

  void dispose() {
    available.dispose();
  }
}

class ShieldWidget extends StatefulWidget {
  final ShieldController controller;
  final VoidCallback? onConsumed;
  final double size;

  const ShieldWidget({
    super.key,
    required this.controller,
    this.onConsumed,
    this.size = 48.0,
  });

  @override
  State<ShieldWidget> createState() => _ShieldWidgetState();
}

class _ShieldWidgetState extends State<ShieldWidget>
    with TickerProviderStateMixin {
  late AnimationController _anim;
  late Animation<double> _scaleAnim;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnim;
  bool _lastAvailable = false;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _scaleAnim = CurvedAnimation(parent: _anim, curve: Curves.elasticOut);
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.92, end: 1.12).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    widget.controller.available.addListener(_onAvailableChanged);
    _lastAvailable = widget.controller.isAvailable;
    // if shield is available at start, pause pulse
    if (_lastAvailable) _pulseController.stop();
  }

  void _onAvailableChanged() {
    final now = widget.controller.isAvailable;
    if (_lastAvailable && !now) {
      // consumed -> play a quick pop + fade animation
      _anim.forward(from: 0.0);
      widget.onConsumed?.call();
    }
    // start/stop pulsing based on availability
    if (now) {
      _pulseController.stop();
    } else {
      _pulseController.repeat(reverse: true);
    }
    setState(() {
      _lastAvailable = now;
    });
  }

  @override
  void dispose() {
    widget.controller.available.removeListener(_onAvailableChanged);
    _anim.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final available = widget.controller.isAvailable;
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // pop effect when consumed
          AnimatedBuilder(
            animation: _scaleAnim,
            builder: (context, child) {
              final s = 1.0 + (_scaleAnim.value * 0.6);
              final opacity = 1.0 - _scaleAnim.value;
              return Opacity(
                opacity: opacity.clamp(0.0, 1.0),
                child: Transform.scale(
                  scale: s,
                  child: Container(
                    width: widget.size * 1.1,
                    height: widget.size * 1.1,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: available
                          ? Colors.blue.shade900.withValues(alpha: 0.45)
                          : Colors.transparent,
                    ),
                  ),
                ),
              );
            },
          ),

          // Shield icon
          AnimatedOpacity(
            duration: const Duration(milliseconds: 200),
            opacity: available ? 1.0 : 0.45,
            child: Icon(
              Icons.shield,
              color: available ? Colors.blue.shade400 : Colors.white38,
              size: widget.size * 0.66,
            ),
          ),
          // Pulsing play overlay when shield is NOT available
          if (!available)
            Positioned.fill(
              child: Center(
                child: AnimatedBuilder(
                  animation: _pulseAnim,
                  builder: (context, child) {
                    return Transform.scale(
                      scale: _pulseAnim.value,
                      child: Opacity(
                        opacity: 0.9,
                        child: Container(
                          width: widget.size * 1.2,
                          height: widget.size * 1.2,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: const Color.fromARGB(
                              199,
                              50,
                              61,
                              78,
                            ).withValues(alpha: 0.25),
                          ),
                          child: Icon(
                            Icons.play_arrow,
                            color: Colors.white.withValues(alpha: 0.9),
                            size: widget.size * 0.25,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}
