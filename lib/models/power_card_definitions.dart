// ─── Power Card System ────────────────────────────────────────────────────────
// Kartlar run başına sıfırlanır (kalıcı değil).
// Her 80km'de bir kart seçim ekranı açılır; 3 rastgele kart önerilir.
// Aynı kart tekrar gelince seviyesi +1 artar (max 5).

enum CardId {
  // Passive
  fuelEfficiency,
  drone,
  doubleEarnings,
  shieldRegen,
  luckField,
  // Active
  energyWave,
  timeSlow,
  emergencyFuel,
  weaponStorm,
  goldRain,
}

class PowerCardDef {
  final CardId id;
  final String name;
  final String emoji;
  final bool isActive; // true = active (button in HUD), false = passive

  /// Seviye başlığı (1..5 arası gösterim metni)
  final List<String> levelDescriptions; // 5 element

  /// Seviyeye göre ana sayısal değer (formüllerde kullanılır)
  final List<double> levelValues; // 5 element

  /// Aktif kartlar için seviyeye göre cooldown (saniye)
  final List<double> cooldowns; // 5 element (pasifler için boş)

  const PowerCardDef({
    required this.id,
    required this.name,
    required this.emoji,
    required this.isActive,
    required this.levelDescriptions,
    required this.levelValues,
    this.cooldowns = const [],
  });
}

const List<PowerCardDef> allPowerCards = [
  // ─── PASSIVE ────────────────────────────────────────────────────────────────
  PowerCardDef(
    id: CardId.fuelEfficiency,
    name: 'Yakıt Verimlisi',
    emoji: '⛽',
    isActive: false,
    levelDescriptions: [
      '%10 daha az yakar',
      '%20 daha az yakar',
      '%32 daha az yakar',
      '%45 daha az yakar',
      'ULTRA: Yakıt hiç bitmez',
    ],
    levelValues: [0.10, 0.20, 0.32, 0.45, 1.0],
  ),

  PowerCardDef(
    id: CardId.drone,
    name: 'Drone Yardımcı',
    emoji: '🤖',
    isActive: false,
    levelDescriptions: [
      '1 koruma dronu — etrafında döner, 5 sn sonra kamikaze',
      '1 drone — daha hızlı yeniden gelir',
      '1 drone — 2 saniyede yeniden gelir',
      '2 koruma dronu',
      'ULTRA: 3 koruma dronu',
    ],
    levelValues: [80, 120, 150, 200, 300],
  ),

  PowerCardDef(
    id: CardId.doubleEarnings,
    name: 'Çift Kazanım',
    emoji: '💎',
    isActive: false,
    levelDescriptions: [
      '+%25 coin',
      '+%50 coin',
      '+%100 coin (2x)',
      '+%150 coin',
      'ULTRA: 3x coin + taşlardan da coin düşer',
    ],
    levelValues: [1.25, 1.50, 2.0, 2.50, 3.0],
  ),

  PowerCardDef(
    id: CardId.shieldRegen,
    name: 'Kalkan Yenilenmesi',
    emoji: '🛡️',
    isActive: false,
    levelDescriptions: [
      'Kalkan %15 hızlı yenilenir',
      'Kalkan %30 hızlı yenilenir',
      'Kalkan %50 hızlı yenilenir',
      'Kalkan %75 hızlı yenilenir',
      'ULTRA: Kalkan kırılmaz',
    ],
    levelValues: [0.15, 0.30, 0.50, 0.75, 1.0],
  ),

  PowerCardDef(
    id: CardId.luckField,
    name: 'Şans Alanı',
    emoji: '🍀',
    isActive: false,
    levelDescriptions: [
      'Nadir item şansı +%10',
      'Nadir item şansı +%20',
      'Nadir item şansı +%35',
      'Nadir item şansı +%50',
      'ULTRA: Her 30sn garantili fuel tank',
    ],
    levelValues: [0.10, 0.20, 0.35, 0.50, 1.0],
  ),

  // ─── ACTIVE ─────────────────────────────────────────────────────────────────
  PowerCardDef(
    id: CardId.energyWave,
    name: 'Enerji Dalgası',
    emoji: '⚡',
    isActive: true,
    levelDescriptions: [
      'Ekranı temizler',
      'Temizler + küçük coin patlaması',
      'Temizler + orta coin patlaması',
      'Temizler + büyük coin patlaması',
      'ULTRA: Temizler + 5sn yeni taş yok',
    ],
    levelValues: [0, 10, 25, 50, 75],
    cooldowns: [45, 40, 35, 28, 20],
  ),

  PowerCardDef(
    id: CardId.timeSlow,
    name: 'Zaman Yavaş.',
    emoji: '⏱️',
    isActive: true,
    levelDescriptions: [
      '3sn — nesneler %40 yavaş',
      '4sn — nesneler %50 yavaş',
      '5sn — nesneler %60 yavaş',
      '7sn — nesneler %70 yavaş',
      'ULTRA: 10sn tam dondurma',
    ],
    levelValues: [3, 4, 5, 7, 10],
    cooldowns: [50, 45, 40, 32, 30],
  ),

  PowerCardDef(
    id: CardId.emergencyFuel,
    name: 'Acil Yakıt',
    emoji: '🔋',
    isActive: true,
    levelDescriptions: [
      '+%30 yakıt',
      '+%50 yakıt',
      '+%70 yakıt',
      '+%85 yakıt',
      'ULTRA: Tam doldurur',
    ],
    levelValues: [0.30, 0.50, 0.70, 0.85, 1.0],
    cooldowns: [60, 55, 48, 40, 30],
  ),

  PowerCardDef(
    id: CardId.weaponStorm,
    name: 'Silah Fırtınası',
    emoji: '💥',
    isActive: true,
    levelDescriptions: [
      'Zincir Lazer — vurduğunu yok eder, yakındaki 2 hedefe sıçrar',
      '+Halka Bombalar — gemiden dışa fırlar',
      '+Alev Lazeri — sağdan sola dönerek yakar',
      'Daha güçlü bombalar, daha sık alev lazeri',
      'ULTRA: Zincir 4 hedefe, 6 bomba, sık alev lazeri',
    ],
    levelValues: [3, 4, 5, 6, 8],
    cooldowns: [55, 50, 45, 38, 35],
  ),

  PowerCardDef(
    id: CardId.goldRain,
    name: 'Altın Yağmuru',
    emoji: '🌟',
    isActive: true,
    levelDescriptions: [
      '10 coin',
      '20 coin + 3 elmas değerinde',
      '35 coin + 5 elmas değerinde',
      '55 coin + 8 elmas değerinde',
      'ULTRA: 100 coin + run boyunca 2x coin',
    ],
    levelValues: [10, 35, 60, 110, 200],
    cooldowns: [50, 48, 42, 35, 40],
  ),
];

// ─── Runtime state (run başına sıfırlanır) ────────────────────────────────────

class CardRunState {
  /// id → level (1-5). Yoksa 0.
  final Map<CardId, int> levels = {};

  /// Aktif kartlar için kalan cooldown (saniye). 0 = hazır.
  final Map<CardId, double> cooldowns = {};

  /// Active effect: timeSlow bitiş zamanı (epoch ms). 0 = yok.
  int timeSlowEndsAt = 0;

  /// Active effect: weaponStorm bitiş zamanı (epoch ms). 0 = yok.
  int weaponStormEndsAt = 0;

  /// Active effect: energyWave spawnBlock bitiş zamanı (epoch ms). 0 = yok.
  int spawnBlockEndsAt = 0;

  /// goldRain ULTRA kalıcı 2x aktif mi?
  bool goldRainUltraActive = false;

  /// Hangi km eşiklerinde kart gösterildi (tekrar çıkmasın)
  final Set<int> usedMilestones = {};

  void reset() {
    levels.clear();
    cooldowns.clear();
    timeSlowEndsAt = 0;
    weaponStormEndsAt = 0;
    spawnBlockEndsAt = 0;
    goldRainUltraActive = false;
    usedMilestones.clear();
  }

  int levelOf(CardId id) => levels[id] ?? 0;
  bool has(CardId id) => levelOf(id) > 0;
  bool isMaxLevel(CardId id) => levelOf(id) >= 5;

  /// Kart seçilince çağrılır
  void pickCard(CardId id) {
    final current = levelOf(id);
    if (current < 5) levels[id] = current + 1;
    // Aktif kart ise cooldown'u baştan başlat
    final def = allPowerCards.firstWhere((c) => c.id == id);
    if (def.isActive) {
      cooldowns[id] = 0; // hazır
    }
  }

  /// Aktif kart kullanıldığında cooldown başlat
  void useActive(CardId id) {
    final def = allPowerCards.firstWhere((c) => c.id == id);
    final lvl = (levelOf(id) - 1).clamp(0, 4);
    cooldowns[id] = def.cooldowns[lvl];
  }

  /// delta saniye: cooldown'ları düşür
  void tickCooldowns(double deltaSeconds) {
    for (final id in cooldowns.keys.toList()) {
      final v = (cooldowns[id]! - deltaSeconds).clamp(0.0, double.infinity);
      cooldowns[id] = v;
    }
  }

  bool isReady(CardId id) => (cooldowns[id] ?? 0) <= 0;

  // ── Passive effect helpers ──────────────────────────────────────────────────

  /// Yakıt çarpanı: 1.0 = normal, 0.0 = hiç yanmaz (ultra)
  double get fuelMultiplier {
    final lvl = levelOf(CardId.fuelEfficiency);
    if (lvl == 0) return 1.0;
    if (lvl >= 5) return 0.0; // sonsuz depo
    return 1.0 -
        allPowerCards
            .firstWhere((c) => c.id == CardId.fuelEfficiency)
            .levelValues[lvl - 1];
  }

  /// Coin çarpanı (DoubleEarnings + GoldRain ULTRA stacks)
  double get coinMultiplier {
    final lvl = levelOf(CardId.doubleEarnings);
    double base = lvl == 0
        ? 1.0
        : allPowerCards
              .firstWhere((c) => c.id == CardId.doubleEarnings)
              .levelValues[lvl - 1];
    if (goldRainUltraActive) base *= 2.0;
    return base;
  }

  /// TimeSlow düşen nesne hız çarpanı (1.0=normal, 0.0=dondurulmuş)
  double get timeSlowFactor {
    if (!isTimeSlowActive) return 1.0;
    const factors = [0.60, 0.50, 0.40, 0.30, 0.0];
    final lvl = levelOf(CardId.timeSlow);
    return factors[(lvl - 1).clamp(0, 4)];
  }

  /// Şans alanı spawn ağırlık çarpanı (nadir itemler için)
  double get rareLuckBonus {
    final lvl = levelOf(CardId.luckField);
    if (lvl == 0) return 0.0;
    return allPowerCards
        .firstWhere((c) => c.id == CardId.luckField)
        .levelValues[lvl - 1];
  }

  /// TimeSlow şu an aktif mi?
  bool get isTimeSlowActive =>
      timeSlowEndsAt > 0 &&
      DateTime.now().millisecondsSinceEpoch < timeSlowEndsAt;

  /// WeaponStorm şu an aktif mi?
  bool get isWeaponStormActive =>
      weaponStormEndsAt > 0 &&
      DateTime.now().millisecondsSinceEpoch < weaponStormEndsAt;

  /// Spawn blok aktif mi (energyWave ultra)
  bool get isSpawnBlocked =>
      spawnBlockEndsAt > 0 &&
      DateTime.now().millisecondsSinceEpoch < spawnBlockEndsAt;

  /// Drone yarıçapı (px). 0 = drone yok.
  double get droneRadius {
    final lvl = levelOf(CardId.drone);
    if (lvl == 0) return 0;
    return allPowerCards
        .firstWhere((c) => c.id == CardId.drone)
        .levelValues[lvl - 1];
  }

  int get droneCount {
    final lvl = levelOf(CardId.drone);
    if (lvl <= 3) return lvl > 0 ? 1 : 0;
    if (lvl == 4) return 2;
    return 3; // ultra
  }

  bool get droneShootsAt => levelOf(CardId.drone) >= 3;
}
