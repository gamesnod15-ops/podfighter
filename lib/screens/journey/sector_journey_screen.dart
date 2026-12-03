import 'package:flutter/material.dart';

/// Sector Journey Screen - Display sector progress and rewards
class SectorJourneyScreen extends StatefulWidget {
  const SectorJourneyScreen({super.key});

  @override
  State<SectorJourneyScreen> createState() => _SectorJourneyScreenState();
}

class _SectorJourneyScreenState extends State<SectorJourneyScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sektör Yolculuğu'),
        backgroundColor: Colors.black87,
      ),
      backgroundColor: Colors.black87,
      body: Center(
        child: Text(
          'Sector Journey Screen - Akan güncellenecek',
          style: TextStyle(color: Colors.cyan),
        ),
      ),
    );
  }
}
