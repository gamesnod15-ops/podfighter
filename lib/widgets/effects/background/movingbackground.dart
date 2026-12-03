import 'package:flutter/material.dart';

class MovingBackground extends StatefulWidget {
  const MovingBackground({super.key});

  @override
  State<MovingBackground> createState() => _MovingBackgroundState();
}

class _MovingBackgroundState extends State<MovingBackground>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 10),
      vsync: this,
    )..repeat();

    _animation = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.linear));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;

    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Stack(
          children: [
            Positioned(
              top: -screenHeight + (_animation.value * screenHeight),
              child: child!,
            ),
            Positioned(top: _animation.value * screenHeight, child: child),
          ],
        );
      },
      child: Image.asset(
        'assets/images/level-bg/level-1-bg.png',
        width: MediaQuery.of(context).size.width,
        fit: BoxFit.cover,
        opacity: const AlwaysStoppedAnimation(0.3),
      ),
    );
  }
}
