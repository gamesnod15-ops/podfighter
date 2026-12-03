class QuestDefinition {
  final String id;
  final String title;
  final String description;
  final String iconAsset;
  final int? target;
  final int? reward;
  final bool Function(Map<String, dynamic> progress, double value) isVisible;
  final bool Function(Map<String, dynamic> progress) isCompleted;
  final bool Function(Map<String, dynamic> progress) isClaimed;

  const QuestDefinition({
    required this.id,
    required this.title,
    required this.description,
    required this.iconAsset,
    this.target,
    this.reward,
    required this.isVisible,
    required this.isCompleted,
    required this.isClaimed,
  });
}

// Örnek taş ve yemek görevleri
final List<QuestDefinition> allQuests = [
  // Her 100km'de bir ulaşma görevi (300km'den 5000km'ye kadar, ödül kademeli artar)
  ...List.generate(48, (i) {
    final km = 300 + i * 100;
    final prevId = i == 0 ? null : 'reach_$i';
    final id = 'reach_${i + 1}';
    int reward;
    if (km < 1000) {
      reward = km * 2;
    } else if (km < 2000) {
      reward = km * 3;
    } else if (km < 3000) {
      reward = km * 4;
    } else {
      reward = km * 5;
    }
    return QuestDefinition(
      id: id,
      title: '$km km\'ye ulaş',
      description: '$km km mesafeye ulaş',
      iconAsset: 'assets/images/icons/rocket-ic.png',
      target: km,
      reward: reward,
      isVisible: (progress, value) => prevId == null
          ? true
          : (progress['${prevId}_claimed'] == true ||
                (progress['${prevId}_reached'] ?? 0) >= (km - 100)),
      isCompleted: (progress) => (progress['${id}_reached'] ?? 0) >= km,
      isClaimed: (progress) => progress['${id}_claimed'] == true,
    );
  }),

  // Her 500 taşta bir taş görevi (500'den 5000'e kadar)
  ...List.generate(10, (i) {
    final stone = (i + 1) * 500;
    final prevId = i == 0 ? null : 'stone_$i';
    final id = 'stone_${i + 1}';
    int reward;
    if (stone <= 2000) {
      reward = stone * 10;
    } else if (stone <= 3500) {
      reward = stone * 15;
    } else {
      reward = stone * 20;
    }
    return QuestDefinition(
      id: id,
      title: '$stone Taş Topla',
      description: '$stone taş topla',
      iconAsset: 'assets/images/icons/mineral-ic.png',
      target: stone,
      reward: reward,
      isVisible: (progress, _) => prevId == null
          ? true
          : (progress['${prevId}_claimed'] == true ||
                (progress['${prevId}_collected'] ?? 0) >= (stone - 500)),
      isCompleted: (progress) => (progress['${id}_collected'] ?? 0) >= stone,
      isClaimed: (progress) => progress['${id}_claimed'] == true,
    );
  }),

  // Her 10 yemekte bir yemek görevi (10'dan 100'e kadar)
  ...List.generate(10, (i) {
    final food = (i + 1) * 10;
    final prevId = i == 0 ? null : 'food_$i';
    final id = 'food_${i + 1}';
    int reward;
    if (food <= 30) {
      reward = food * 100;
    } else if (food <= 60) {
      reward = food * 150;
    } else {
      reward = food * 200;
    }
    return QuestDefinition(
      id: id,
      title: 'Uzayda $food Yemek Topla',
      description: '$food adet yiyecek topla (300km sonrası açılır)',
      iconAsset: 'assets/images/icons/space-food-ic.png',
      target: food,
      reward: reward,
      isVisible: (progress, value) => (prevId == null
          ? true
          : (progress['${prevId}_claimed'] == true ||
                (progress['${prevId}_collected'] ?? 0) >= (food - 10))),
      isCompleted: (progress) => (progress['${id}_collected'] ?? 0) >= food,
      isClaimed: (progress) => progress['${id}_claimed'] == true,
    );
  }),
];
