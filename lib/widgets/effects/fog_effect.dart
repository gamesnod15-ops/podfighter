import 'package:flutter/material.dart';
import 'dart:math';

class FogEffect extends StatefulWidget {
  final bool active;

  const FogEffect({super.key, this.active = true});

  @override
  State<FogEffect> createState() => _FogEffectState();
}

class _FogEffectState extends State<FogEffect>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;
  Animation<double>? _animation;
  final List<String> fogImages = [
    'assets/images/effects/fog.png',
    'assets/images/effects/fog-2.png',
    'assets/images/effects/fog-3.png',
  ];
  late String selectedFogImage;
  int _currentFogIndex = 0;

  void _updateFogImage() {
    setState(() {
      _currentFogIndex = (_currentFogIndex + 1) % fogImages.length;
      selectedFogImage = fogImages[_currentFogIndex];
    });
  }

  void _startController() {
    _controller ??= AnimationController(
      duration: const Duration(seconds: 10),
      vsync: this,
    )..repeat();

    _animation ??=
        Tween<double>(begin: -1.0, end: 1.0).animate(
          CurvedAnimation(parent: _controller!, curve: Curves.linear),
        )..addStatusListener((status) {
          if (status == AnimationStatus.completed ||
              status == AnimationStatus.dismissed) {
            _updateFogImage();
          }
        });

    selectedFogImage = fogImages[_currentFogIndex];
  }

  void _stopController() {
    _animation = null;
    _controller?.dispose();
    _controller = null;
  }

  @override
  void initState() {
    super.initState();
    if (widget.active) _startController();
  }

  @override
  void dispose() {
    _stopController();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant FogEffect oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Select a new random fog image whenever the widget updates
    selectedFogImage = fogImages[Random().nextInt(fogImages.length)];
    if (oldWidget.active != widget.active) {
      if (widget.active) {
        _startController();
      } else {
        _stopController();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    if (_animation == null) return const SizedBox.shrink();

    return Stack(
      children: List.generate(fogImages.length, (index) {
        double xOffset;
        if (index % 3 == 0) {
          xOffset = 0; // Center
        } else if (index % 3 == 1) {
          xOffset = -screenWidth * 0.3; // Left
        } else {
          xOffset = screenWidth * 0.3; // Right
        }

        return AnimatedBuilder(
          animation: _animation!,
          builder: (context, child) {
            return Transform.translate(
              offset: Offset(
                xOffset,
                (_animation!.value * screenHeight) +
                    (index * 250), // Adjusted spacing between fogs
              ),
              child: child,
            );
          },
          child: Image.asset(
            fogImages[index],
            width: MediaQuery.of(context).size.width,
            height: screenHeight * 0.6, // Adjust height for better visibility
            opacity: AlwaysStoppedAnimation(0.1),
          ),
        );
      }),
    );
  }
}
