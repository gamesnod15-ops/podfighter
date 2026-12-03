import 'package:flutter/material.dart';

/// Tap effect for visual feedback
class TapEffect {
  final double x;
  final double y;
  final double time;

  TapEffect({required this.x, required this.y, required this.time});
}

/// Floating score display
class FloatingScore {
  double x;
  double y;
  int points;
  double time;

  FloatingScore({
    required this.x,
    required this.y,
    required this.points,
    required this.time,
  });
}

/// Floating text for messages
class FloatingText {
  double x;
  double y;
  String text;
  double time;
  double lifetime;
  Color color;

  FloatingText({
    required this.x,
    required this.y,
    required this.text,
    this.time = 0.0,
    this.lifetime = 2.0,
    this.color = Colors.white,
  });

  bool get isExpired => time >= lifetime;

  double get opacity => 1.0 - (time / lifetime);
}

/// Progress goal system
class DistanceGoalSystem {
  int upgradeLevel = 0;
  double currentGoalKm = 10.0;
  double kumulatifMesafe = 0.0;
  List<int> tamamlananSektorler = [];

  double get nextGoalKm => currentGoalKm * (1.0 + (upgradeLevel * 0.1));

  double get progressPercent => (kumulatifMesafe / nextGoalKm).clamp(0.0, 1.0);

  void updateProgress(double km) {
    kumulatifMesafe += km;
  }

  void completeSector(int sectorId) {
    if (!tamamlananSektorler.contains(sectorId)) {
      tamamlananSektorler.add(sectorId);
    }
  }

  void upgradeGoal() {
    upgradeLevel++;
  }

  void reset() {
    kumulatifMesafe = 0.0;
  }
}

/// Space coin system
class SpaceCoinSystem {
  int totalCoins = 0;

  SpaceCoinSystem({this.totalCoins = 0});

  void addCoins(int amount) {
    totalCoins = (totalCoins + amount).clamp(0, 999999999);
  }

  void removeCoins(int amount) {
    totalCoins = (totalCoins - amount).clamp(0, totalCoins);
  }

  bool canAfford(int cost) => totalCoins >= cost;

  void reset() {
    totalCoins = 0;
  }
}
