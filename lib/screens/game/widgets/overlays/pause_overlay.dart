import 'package:flutter/material.dart';

/// Pause overlay
class PauseOverlay extends StatelessWidget {
  final VoidCallback onResume;
  final VoidCallback onMenu;
  final VoidCallback onSettings;

  const PauseOverlay({
    required this.onResume,
    required this.onMenu,
    required this.onSettings,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.black87.withValues(alpha: 0.9),
      child: Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'DURAKLATILDI',
              style: TextStyle(color: Colors.cyan, fontSize: 24),
            ),
            const SizedBox(height: 30),
            ElevatedButton(onPressed: onResume, child: const Text('Devam Et')),
            const SizedBox(height: 10),
            ElevatedButton(onPressed: onSettings, child: const Text('Ayarlar')),
            const SizedBox(height: 10),
            ElevatedButton(onPressed: onMenu, child: const Text('Menüye Dön')),
          ],
        ),
      ),
    );
  }
}
