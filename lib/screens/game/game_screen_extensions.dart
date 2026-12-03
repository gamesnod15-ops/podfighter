part of 'game_screen.dart';

extension on _GameScreenState {
  /// Returns a random xPosition (0..1) that keeps a `objWidth`-wide object
  /// at least 10 px inside the screen on both sides.
  double _safeRandomX(Random random, {double objWidth = 75.0}) {
    if (!mounted) return random.nextDouble();
    final screenW = MediaQuery.of(context).size.width;
    const margin = 10.0;
    final minX = margin / screenW;
    final maxX = (screenW - objWidth - margin) / screenW;
    if (maxX <= minX) return random.nextDouble();
    return minX + random.nextDouble() * (maxX - minX);
  }

  /// Silah seviyesi ve aktif pod'a göre mermi hasarını hesaplar.
  /// %10 kritik vuruş şansı — krit hasar ×2.
  /// Standart pod (L1-L10) temel hasar aralıkları:
  /// L1:10-15 | L2:20-25 | L3:30-40 | L4:45-55 | L5:60-70
  /// L6:80-95 | L7:105-120 | L8:130-150 | L9:160-180 | L10:200-230
  /// Pod çarpanları: Warmachine×1.8 | Retro×1.5 | Interceptor×1.3
  ({int damage, bool isCrit}) _calcBulletDamage() {
    final int level = _weaponLevel.clamp(0, 10);
    int dmgMin, dmgMax;
    switch (level) {
      case 1:
        dmgMin = 10;
        dmgMax = 15;
      case 2:
        dmgMin = 20;
        dmgMax = 25;
      case 3:
        dmgMin = 30;
        dmgMax = 40;
      case 4:
        dmgMin = 45;
        dmgMax = 55;
      case 5:
        dmgMin = 60;
        dmgMax = 70;
      case 6:
        dmgMin = 80;
        dmgMax = 95;
      case 7:
        dmgMin = 105;
        dmgMax = 120;
      case 8:
        dmgMin = 130;
        dmgMax = 150;
      case 9:
        dmgMin = 160;
        dmgMax = 180;
      case 10:
        dmgMin = 200;
        dmgMax = 230;
      default:
        return (damage: 0, isCrit: false);
    }
    double multiplier = 1.0;
    if (_activeSkinId == 'skinpod-warmachine') {
      multiplier = 1.8;
    } else if (_activeSkinId == 'skinpod-retro') {
      multiplier = 1.5;
    } else if (_activeSkinId == 'skinpod-p3roll') {
      multiplier = 1.3;
    }
    final rng = Random();
    final base = dmgMin + rng.nextInt(dmgMax - dmgMin + 1);
    final isCrit = rng.nextDouble() < 0.10;
    final finalDmg = (base * multiplier * (isCrit ? 2.0 : 1.0)).round();
    return (damage: finalDmg, isCrit: isCrit);
  }

  void _showFloatingText(
    double x,
    double y,
    String text, {
    bool isCrit = false,
  }) {
    final id = _nextUniqueId++;
    final ft = FloatingText(x: x, y: y, text: text, id: id, isCrit: isCrit);
    _setState_(() {
      _floatingTexts.add(ft);
    });
    // _AnimatedDamageText kendi 900ms animasyonunu yönetir; biz sadece listeden sileriz
    Future.delayed(const Duration(milliseconds: 950), () {
      if (!mounted) return;
      _setState_(() {
        _floatingTexts.removeWhere((e) => e.id == id);
      });
    });
  }
}
