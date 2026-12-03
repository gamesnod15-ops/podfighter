import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pod_fighter/l10n/app_localizations.dart';
import '../../services/storage_service.dart';

class MeterBarProgress extends StatelessWidget {
  final double value;
  final double maxValue;
  final int barCount;
  final double barWidth;
  final double barHeight;
  final double spacing;

  const MeterBarProgress({
    super.key,
    required this.value,
    required this.maxValue,
    this.barCount = 8,
    this.barWidth = 18,
    this.barHeight = 8,
    this.spacing = 6,
  });

  @override
  Widget build(BuildContext context) {
    final filledBars = ((value / maxValue) * barCount)
        .clamp(0, barCount)
        .round();
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(barCount, (i) {
        final isFilled = i < filledBars;
        return Container(
          width: barWidth,
          height: barHeight,
          margin: EdgeInsets.symmetric(horizontal: spacing / 2),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            gradient: isFilled
                ? LinearGradient(
                    colors: [
                      const Color.fromARGB(255, 70, 7, 82),
                      const Color.fromARGB(255, 178, 12, 68),
                    ],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  )
                : null,
            color: isFilled
                ? null
                : const Color.fromARGB(
                    255,
                    62,
                    70,
                    123,
                  ).withValues(alpha: 0.38),
            boxShadow: isFilled
                ? [
                    BoxShadow(
                      color: Colors.purpleAccent.withValues(alpha: 0.3),
                      blurRadius: 6,
                      spreadRadius: 1,
                    ),
                  ]
                : [],
          ),
        );
      }),
    );
  }
}

typedef UpgradeCallback = void Function(dynamic coinSystem, dynamic goalSystem);

class UpgradeShopScreen extends StatefulWidget {
  final dynamic coinSystem;
  final dynamic goalSystem;
  final dynamic onUpgrade;

  const UpgradeShopScreen({
    super.key,
    this.coinSystem,
    this.goalSystem,
    this.onUpgrade,
  });

  @override
  State<UpgradeShopScreen> createState() => _UpgradeShopScreenState();
}

class _UpgradeShopScreenState extends State<UpgradeShopScreen> {
  int speedLevel = 0;
  int goldLevel = 0;
  int weaponLevel = 0;
  int rocketLevel = 0;
  double coins = 0;
  double goldMultiplier = 1.0;
  double _highestReach = 0;
  bool loading = true;

  final List<_UpgradeFloatEffect> _upgradeEffects = [];
  final Random _rng = Random();

  void _spawnUpgradeEffects() {
    for (int i = 0; i < 5; i++) {
      final id = DateTime.now().millisecondsSinceEpoch + i;
      final effect = _UpgradeFloatEffect(
        id: id,
        startX: 0.1 + _rng.nextDouble() * 0.8,
      );
      setState(() => _upgradeEffects.add(effect));
      Future.delayed(const Duration(milliseconds: 2100), () {
        if (mounted) {
          setState(() => _upgradeEffects.removeWhere((e) => e.id == id));
        }
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _loadUpgrades();
  }

  Future<void> _loadUpgrades() async {
    // StorageService'den seviyeleri, coinleri ve altın katsayısını yükle
    final prefs = await StorageService.getSpaceCoins();
    final speed = await StorageService.getInt('pod_speed_level') ?? 0;
    final goldLvl = await StorageService.getInt('gold_multiplier_level') ?? 0;
    final multiplier = await StorageService.getGoldMultiplier();
    final weaponLvl = await StorageService.getWeaponLevel();
    final rocketLvl = await StorageService.getRocketLevel();
    final highestReach = await StorageService.getHighestReach();
    setState(() {
      coins = prefs;
      speedLevel = speed;
      goldLevel = goldLvl;
      goldMultiplier = multiplier;
      weaponLevel = weaponLvl;
      rocketLevel = rocketLvl;
      _highestReach = highestReach;
      loading = false;
    });
  }

  Future<void> _upgrade(String type) async {
    if (loading) return;
    int currentLevel;
    int cost;
    if (type == 'speed') {
      currentLevel = speedLevel;
      cost = 100 + currentLevel * 50;
    } else if (type == 'gold') {
      currentLevel = goldLevel;
      cost = 120 + currentLevel * 60;
    } else if (type == 'weapon') {
      currentLevel = weaponLevel;
      const List<int> wCosts = [
        500,
        1000,
        2000,
        3500,
        5000,
        7500,
        10000,
        15000,
        20000,
        30000,
      ];
      cost = currentLevel < wCosts.length ? wCosts[currentLevel] : 0;
    } else if (type == 'rocket') {
      currentLevel = rocketLevel;
      cost = 300 + currentLevel * 150;
    } else {
      return;
    }
    if (coins < cost) {
      _showInsufficientCoinsDialog();
      return;
    }
    setState(() {
      coins -= cost;
      widget.coinSystem.totalCoins = coins;
      if (type == 'speed') {
        speedLevel++;
        widget.goalSystem.upgradeLevel = speedLevel;
        // Hız yükseltmesi
        final newGoal = 150.0 + (speedLevel * 10.0);
        StorageService.saveCurrentGoalKm(newGoal);
        StorageService.setInt('pod_speed_level', speedLevel);
        StorageService.saveGoalUpgradeLevel(speedLevel);
      } else if (type == 'gold') {
        goldLevel++;
        goldMultiplier = 1.0 + goldLevel * 0.1;
        StorageService.setInt('gold_multiplier_level', goldLevel);
        StorageService.saveGoldMultiplier(goldMultiplier);
      } else if (type == 'weapon') {
        weaponLevel++;
        StorageService.setWeaponLevel(weaponLevel);
      } else if (type == 'rocket') {
        rocketLevel++;
        StorageService.setRocketLevel(rocketLevel);
      }
    });
    await StorageService.saveSpaceCoins(coins);
    HapticFeedback.mediumImpact();
    _spawnUpgradeEffects();
    if (widget.onUpgrade != null) {
      widget.onUpgrade!(widget.coinSystem, widget.goalSystem);
    }
  }

  void _showInsufficientCoinsDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.grey.shade900,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: Colors.red.withValues(alpha: 0.5), width: 2),
        ),
        title: Row(
          children: [
            Icon(Icons.warning, color: Colors.red, size: 28),
            SizedBox(width: 10),
            Text(
              AppLocalizations.of(context)!.insufficient_coins_title,
              style: TextStyle(color: Colors.white),
            ),
          ],
        ),
        content: Text(
          AppLocalizations.of(context)!.insufficient_coins_message,
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              AppLocalizations.of(context)!.ok,
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(child: CircularProgressIndicator());
    }
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 16),
                  _upgradeTile(
                    AppLocalizations.of(context)!.upgrade_speed_title,
                    speedLevel,
                    () => _upgrade('speed'),
                    isGold: false,
                  ),
                  _upgradeTile(
                    AppLocalizations.of(context)!.gold_multiplier_title,
                    goldLevel,
                    () => _upgrade('gold'),
                    isGold: true,
                  ),
                  _weaponUpgradeTile(),
                  _rocketUpgradeTile(),
                ],
              ),
            ),
          ),
          // Floating "+" upgrade effects
          ..._upgradeEffects.map(
            (effect) => TweenAnimationBuilder<double>(
              key: ValueKey(effect.id),
              tween: Tween(begin: 0.0, end: 1.0),
              duration: const Duration(milliseconds: 2000),
              builder: (context, t, _) {
                final screenW = MediaQuery.of(context).size.width;
                final screenH = MediaQuery.of(context).size.height;
                final x = screenW * effect.startX;
                final y = screenH * 0.55 - t * 180;
                final opacity = (1.0 - t).clamp(0.0, 1.0);
                return Positioned(
                  left: x,
                  top: y,
                  child: IgnorePointer(
                    child: Opacity(
                      opacity: opacity,
                      child: Text(
                        '+',
                        style: TextStyle(
                          color: Colors.cyanAccent,
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          shadows: const [
                            Shadow(color: Colors.cyan, blurRadius: 10),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _upgradeTile(
    String title,
    int level,
    VoidCallback onUpgrade, {
    bool isGold = false,
  }) {
    int cost = isGold ? 120 + level * 60 : 100 + level * 50;
    return Card(
      color: isGold
          ? Colors.amber.withAlpha(20)
          : Colors.cyanAccent.withValues(alpha: 0.08),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(4),
        side: BorderSide(color: Colors.grey.shade400, width: 1),
      ),
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Theme(
        data: Theme.of(context).copyWith(
          dividerColor: Colors.transparent,
          unselectedWidgetColor: Colors.white70,
          colorScheme: Theme.of(context).colorScheme.copyWith(
            surface: isGold
                ? Colors.amber.withAlpha(20)
                : Colors.cyanAccent.withValues(alpha: 0.08),
          ),
        ),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          title: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white),
                  borderRadius: BorderRadius.circular(2),
                ),
                child: Image.asset(
                  isGold
                      ? "assets/images/coin.png"
                      : "assets/images/pod-motor.png",
                  width: 40,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      AppLocalizations.of(context)!.level_label(level),
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          subtitle: null,
          trailing: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: isGold
                  ? Colors.amber.withAlpha(60)
                  : Colors.greenAccent.withValues(alpha: 0.2),
              foregroundColor: isGold ? Colors.amber : Colors.greenAccent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(4),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
            onPressed: onUpgrade,
            child: Text('$cost 🪙'),
          ),
          children: [
            Container(
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.05),
              ),
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!isGold) ...[
                    Text(
                      AppLocalizations.of(context)!.upgrade_speed_desc_long,
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      AppLocalizations.of(
                        context,
                      )!.current_speed(150 + level * 5),
                      style: const TextStyle(
                        color: Colors.lightBlueAccent,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      AppLocalizations.of(
                        context,
                      )!.next_speed(150 + (level + 1) * 5),
                      style: const TextStyle(
                        color: Colors.greenAccent,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ] else ...[
                    Text(
                      AppLocalizations.of(context)!.gold_multiplier_desc,
                      style: TextStyle(color: Colors.amberAccent, fontSize: 13),
                    ),
                    SizedBox(height: 10),
                    Text(
                      AppLocalizations.of(
                        context,
                      )!.gold_multiplier_current(goldMultiplier),
                      style: TextStyle(
                        color: Colors.amber,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _weaponUpgradeTile() {
    final bool locked = _highestReach < 300;
    const List<int> wCosts = [
      500,
      1000,
      2000,
      3500,
      5000,
      7500,
      10000,
      15000,
      20000,
      30000,
    ];
    final int cost = weaponLevel < wCosts.length ? wCosts[weaponLevel] : 0;
    final bool maxed = weaponLevel >= 10;

    // --- LOCKED TILE ---
    if (locked) {
      return Card(
        color: Colors.white.withValues(alpha: 0.04),
        margin: const EdgeInsets.symmetric(vertical: 8),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            showDialog(
              context: context,
              builder: (ctx) => AlertDialog(
                backgroundColor: Colors.grey.shade900,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: Colors.orangeAccent.withValues(alpha: 0.5),
                    width: 2,
                  ),
                ),
                title: Row(
                  children: const [
                    Icon(Icons.lock, color: Colors.orangeAccent),
                    SizedBox(width: 8),
                    Text('Kilitli', style: TextStyle(color: Colors.white)),
                  ],
                ),
                content: const Text(
                  '🚀 Bu özelliği açmak için toplam 300 km mesafeye ulaşın!',
                  style: TextStyle(color: Colors.white70),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text(
                      'Tamam',
                      style: TextStyle(color: Colors.orangeAccent),
                    ),
                  ),
                ],
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.white30),
                    borderRadius: BorderRadius.circular(2),
                  ),
                  padding: const EdgeInsets.all(4),
                  child: const Icon(
                    Icons.flash_on,
                    color: Colors.white30,
                    size: 32,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Silah Sistemi',
                        style: TextStyle(
                          color: Colors.white38,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Text(
                        'Seviye 0',
                        style: TextStyle(color: Colors.white24, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.lock, color: Colors.white30, size: 22),
              ],
            ),
          ),
        ),
      );
    }

    // --- UNLOCKED TILE ---
    return Card(
      color: Colors.redAccent.withValues(alpha: 0.10),
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Theme(
        data: Theme.of(context).copyWith(
          dividerColor: Colors.transparent,
          unselectedWidgetColor: Colors.white70,
          colorScheme: Theme.of(context).colorScheme.copyWith(
            surface: Colors.redAccent.withValues(alpha: 0.10),
          ),
        ),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          title: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white),
                  borderRadius: BorderRadius.circular(2),
                ),
                padding: const EdgeInsets.all(4),
                child: const Icon(
                  Icons.flash_on,
                  color: Colors.orangeAccent,
                  size: 32,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Silah Sistemi',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Seviye $weaponLevel${maxed ? " (Maks)" : ""}',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          trailing: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: maxed
                  ? Colors.grey.withValues(alpha: 0.3)
                  : Colors.redAccent.withValues(alpha: 0.3),
              foregroundColor: maxed ? Colors.grey : Colors.redAccent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(4),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
            onPressed: maxed ? null : () => _upgrade('weapon'),
            child: Text(maxed ? 'Maks' : '$cost 🪙'),
          ),
          children: [
            Container(
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.05),
              ),
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Pod, tehlikeli kayalara otomatik ateş eder ve onları patlatır.',
                    style: TextStyle(color: Colors.white54, fontSize: 13),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    weaponLevel == 0
                        ? '⚠️ Henüz aktif değil – Seviye 1 alın'
                        : '✅ Aktif – Ateş hızı: Seviye $weaponLevel',
                    style: TextStyle(
                      color: weaponLevel == 0
                          ? Colors.orangeAccent
                          : Colors.greenAccent,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _rocketUpgradeTile() {
    final bool locked = _highestReach < 300;
    final int cost = 300 + rocketLevel * 150;
    final bool maxed = rocketLevel >= 3;

    // --- LOCKED TILE ---
    if (locked) {
      return Card(
        color: Colors.white.withValues(alpha: 0.04),
        margin: const EdgeInsets.symmetric(vertical: 8),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            showDialog(
              context: context,
              builder: (ctx) => AlertDialog(
                backgroundColor: Colors.grey.shade900,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: Colors.orangeAccent.withValues(alpha: 0.5),
                    width: 2,
                  ),
                ),
                title: Row(
                  children: const [
                    Icon(Icons.lock, color: Colors.orangeAccent),
                    SizedBox(width: 8),
                    Text('Kilitli', style: TextStyle(color: Colors.white)),
                  ],
                ),
                content: const Text(
                  '🚀 Bu özelliği açmak için toplam 300 km mesafeye ulaşın!',
                  style: TextStyle(color: Colors.white70),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text(
                      'Tamam',
                      style: TextStyle(color: Colors.orangeAccent),
                    ),
                  ),
                ],
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.white30),
                    borderRadius: BorderRadius.circular(2),
                  ),
                  padding: const EdgeInsets.all(4),
                  child: const Icon(
                    Icons.rocket_launch,
                    color: Colors.white30,
                    size: 32,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Roket Fırlatıcı',
                        style: TextStyle(
                          color: Colors.white38,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Text(
                        'Seviye 0',
                        style: TextStyle(color: Colors.white24, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.lock, color: Colors.white30, size: 22),
              ],
            ),
          ),
        ),
      );
    }

    // --- UNLOCKED TILE ---
    return Card(
      color: Colors.deepOrangeAccent.withValues(alpha: 0.10),
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Theme(
        data: Theme.of(context).copyWith(
          dividerColor: Colors.transparent,
          unselectedWidgetColor: Colors.white70,
          colorScheme: Theme.of(context).colorScheme.copyWith(
            surface: Colors.deepOrangeAccent.withValues(alpha: 0.10),
          ),
        ),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          title: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white),
                  borderRadius: BorderRadius.circular(2),
                ),
                padding: const EdgeInsets.all(4),
                child: const Icon(
                  Icons.rocket_launch,
                  color: Colors.deepOrangeAccent,
                  size: 32,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Roket Fırlatıcı',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Seviye $rocketLevel${maxed ? " (Maks)" : ""}',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          trailing: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: maxed
                  ? Colors.grey.withValues(alpha: 0.3)
                  : Colors.deepOrangeAccent.withValues(alpha: 0.3),
              foregroundColor: maxed ? Colors.grey : Colors.deepOrangeAccent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(4),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
            onPressed: maxed ? null : () => _upgrade('rocket'),
            child: Text(maxed ? 'Maks' : '$cost 🪙'),
          ),
          children: [
            Container(
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.05),
              ),
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '20 saniyede bir ekranın ortasına roket fırlatır ve patlayarak kayaları yok eder.',
                    style: TextStyle(color: Colors.white54, fontSize: 13),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    rocketLevel == 0
                        ? '⚠️ Henüz aktif değil – Seviye 1 alın'
                        : '✅ Aktif – Patlama gücü: Seviye $rocketLevel',
                    style: TextStyle(
                      color: rocketLevel == 0
                          ? Colors.orangeAccent
                          : Colors.greenAccent,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UpgradeFloatEffect {
  final int id;
  final double startX; // fraction 0..1 across screen width

  _UpgradeFloatEffect({required this.id, required this.startX});
}
