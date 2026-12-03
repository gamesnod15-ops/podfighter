import 'dart:math';

class PodSkin {
  final String id;
  final String name;
  final String assetPath;

  PodSkin({required this.id, required this.name, required this.assetPath});
}

/// Kart nadirlik seviyeleri ve hiyerarşisi:
/// elementary (yellow) < normal (gray) < supernova (green) < legendary (blue)
class SkinCard {
  final String id;
  final String podSkinId;

  /// 'elementary' | 'legendary' | 'supernova' | 'normal'
  final String cardType;
  final String? rewardType;
  final int rewardAmount;
  bool isOpened;

  SkinCard({
    required this.id,
    required this.podSkinId,
    required this.cardType,
    this.rewardType,
    this.rewardAmount = 0,
    this.isOpened = false,
  });

  bool get isRewardCard =>
      rewardType != null && rewardType!.isNotEmpty && rewardAmount > 0;
}

// Kullanıcının sahip olduğu skinler ve kartlar için koleksiyonlar
class UserSkinCollection {
  final List<String> ownedPodSkins;
  final List<SkinCard> skinCards;
  String? activeSkinId;

  UserSkinCollection({
    required this.ownedPodSkins,
    required this.skinCards,
    this.activeSkinId,
  });
}

const String defaultPodSkinId = '__default__';
const String defaultPodSkinName = 'Standart Pod';
const String defaultPodSkinAssetPath = 'assets/images/pod.png';
const String defaultAvatarAssetPath =
    'assets/images/avatars/ast-head-avatar.png';

/// Kart tipi → kart görseli eşlemesi
String cardAssetForType(String cardType) {
  switch (cardType) {
    case 'elementary':
      return 'assets/images/skin/cards/card-yellow.png';
    case 'legendary':
      return 'assets/images/skin/cards/card-blue.png';
    case 'supernova':
      return 'assets/images/skin/cards/card-green.png';
    case 'normal':
      return 'assets/images/skin/cards/card-gray.png';
    default:
      return 'assets/images/skin/cards/card-gray.png';
  }
}

/// Kart tipine göre mevcut tüm pod skin'leri döner
List<PodSkin> podSkinsForCardType(String cardType) {
  switch (cardType) {
    case 'elementary':
      return [
        PodSkin(
          id: 'skinpod-dark-energy',
          name: 'Dark Energy',
          assetPath:
              'assets/images/skin/pods/elementary/skinpod-dark-energy.png',
        ),
        PodSkin(
          id: 'skinpod-elementary',
          name: 'Elementary',
          assetPath:
              'assets/images/skin/pods/elementary/skinpod-elementary.png',
        ),
        PodSkin(
          id: 'skinpod-orange-b',
          name: 'Orange B',
          assetPath: 'assets/images/skin/pods/elementary/skinpod-orange b.png',
        ),
        PodSkin(
          id: 'skinpod-prime',
          name: 'Prime',
          assetPath: 'assets/images/skin/pods/elementary/skinpod-prime.png',
        ),
      ];
    case 'legendary':
      return [
        PodSkin(
          id: 'skinpod-alien',
          name: 'Alien',
          assetPath: 'assets/images/skin/pods/legendary/skinpod-alien.png',
        ),
        PodSkin(
          id: 'skinpod-commander',
          name: 'Commander',
          assetPath: 'assets/images/skin/pods/legendary/skinpod-commander.png',
        ),
        PodSkin(
          id: 'skinpod-cyberpunk',
          name: 'Cyberpunk',
          assetPath: 'assets/images/skin/pods/legendary/skinpod-cyberpunk.png',
        ),
        PodSkin(
          id: 'skinpod-ice',
          name: 'Ice',
          assetPath: 'assets/images/skin/pods/legendary/skinpod-ice.png',
        ),
        PodSkin(
          id: 'skinpod-ice-2',
          name: 'Ice 2',
          assetPath: 'assets/images/skin/pods/legendary/skinpod-ice-2.png',
        ),
        PodSkin(
          id: 'skinpod-predator',
          name: 'Predator',
          assetPath: 'assets/images/skin/pods/legendary/skinpod-predator.png',
        ),
      ];
    case 'supernova':
      return [
        PodSkin(
          id: 'skinpod-alies',
          name: 'Alies',
          assetPath: 'assets/images/skin/pods/supernova/skinpod-alies.png',
        ),
        PodSkin(
          id: 'skinpod-p1roll',
          name: 'P1 Roll',
          assetPath: 'assets/images/skin/pods/supernova/skinpod-p1roll.png',
        ),
        PodSkin(
          id: 'skinpod-p2roll',
          name: 'P2 Roll',
          assetPath: 'assets/images/skin/pods/supernova/skinpod-p2roll.png',
        ),
        PodSkin(
          id: 'skinpod-p3roll',
          name: 'P3 Roll',
          assetPath: 'assets/images/skin/pods/supernova/skinpod-p3roll.png',
        ),
        PodSkin(
          id: 'skinpod-retro',
          name: 'Retro',
          assetPath: 'assets/images/skin/pods/supernova/skinpod-retro.png',
        ),
        PodSkin(
          id: 'skinpod-richer',
          name: 'Richer',
          assetPath: 'assets/images/skin/pods/supernova/skinpod-richer.png',
        ),
        PodSkin(
          id: 'skinpod-warmachine',
          name: 'War Machine',
          assetPath: 'assets/images/skin/pods/supernova/skinpod-warmachine.png',
        ),
      ];
    case 'normal':
    default:
      return [
        PodSkin(
          id: 'silverpod-burning',
          name: 'Burning',
          assetPath: 'assets/images/skin/pods/normal/silverpod-burning.png',
        ),
        PodSkin(
          id: 'skinpod-dark',
          name: 'Dark',
          assetPath: 'assets/images/skin/pods/normal/skinpod-dark.png',
        ),
        PodSkin(
          id: 'skinpod-purple',
          name: 'Purple',
          assetPath: 'assets/images/skin/pods/normal/skinpod-purple.png',
        ),
        PodSkin(
          id: 'skinpod-silver',
          name: 'Silver',
          assetPath: 'assets/images/skin/pods/normal/skinpod-silver.png',
        ),
        PodSkin(
          id: 'skinpod-yellow',
          name: 'Yellow',
          assetPath: 'assets/images/skin/pods/normal/skinpod-yellow.png',
        ),
      ];
  }
}

/// Kart tipi için rassal bir pod skin seçer (yoksa null)
PodSkin? randomPodSkinForCardType(String cardType) {
  final list = podSkinsForCardType(cardType);
  if (list.isEmpty) return null;
  return list[Random().nextInt(list.length)];
}

List<PodSkin> allPodSkins() {
  return [
    ...podSkinsForCardType('normal'),
    ...podSkinsForCardType('elementary'),
    ...podSkinsForCardType('supernova'),
    ...podSkinsForCardType('legendary'),
  ];
}

/// Her pod için Türkçe 4 cümlelik açıklama
const Map<String, String> _podDescriptions = {
  '__default__':
      'Dengeli silah ve sağlam zırhla donatılmış güvenilir başlangıç aracı. Her göreve uyarlanabilir.',
  'silverpod-burning':
      'Aşırı enerji reaktörüyle sürekli alev saçan hız makinesi. Ani patlamalarla düşmanı şaşırtır.',
  'skinpod-dark':
      'Radar görünürlüğü düşük, sessiz motorlu gizlilik uzmanı. Karanlık bölgelerde hakimdir.',
  'skinpod-purple':
      'Psikonik enerjiyle güçlendirilmiş egzotik savaş platformu. Sıradan zırhları geçersiz kılar.',
  'skinpod-silver':
      'Titanyum gövde ve güçlü kalkan jeneratörüyle savunma şampiyonu. Uzun soluklu savaşlarda öne çıkar.',
  'skinpod-yellow':
      'Plazma reaktörüyle elektrik deşarjı yapan enerji uzmanı. Yıldırıma karşı tam dirençlidir.',
  'skinpod-dark-energy':
      'Karanlık madde teknolojisiyle inşa edilmiş gizemli saldırı aracı. Beklenmedik yörüngelerden vurur.',
  'skinpod-elementary':
      'Parçacık fiziğini silaha dönüştüren öncü tasarım. Atom düzeyinde zırh delme kapasitesine sahiptir.',
  'skinpod-orange-b':
      'Yanıcı gaz jetiyle ateş hasarını artıran termal saldırı uzmanı. Kamufle hedefleri ısıyla bulur.',
  'skinpod-prime':
      'Galaksi liglerinin favori dengeli modeli. Hız ve hasar arasında kusursuz denge kurar.',
  'skinpod-alien':
      'Uzaylı teknolojisiyle kendini onarabilen hibrit platform. Pilot ile zihinsel bağ kurarak refleksleri artırır.',
  'skinpod-commander':
      'Filo komutası için tasarlanmış taktik amiral gemisi. Ağır zırha rağmen olağanüstü hızlıdır.',
  'skinpod-cyberpunk':
      'Neon devre yükseltmeleriyle kentsel savaşa özel yapılandırılmış model. Anlık yazılım adaptasyonu sağlar.',
  'skinpod-ice':
      'Kriyojenik silahıyla hedefleri donduran soğuk uzman. Donmuş sektörlerde rakipsizdir.',
  'skinpod-ice-2':
      'Ice serisinin gelişmiş versiyonu; çift katmanlı kalkan ve geniş açılı dondurucu silahla donatılmıştır.',
  'skinpod-predator':
      'Yapay zekâlı hedef kilitleme ve gizlenme moduyla av ustası. Baskın görevlerinde tartışmasız lider.',
  'skinpod-alies':
      'Müttefik podlara enerji aktarabilen takım oyuncusu. Dalga saldırısıyla çoklu hedef etkisizleştirir.',
  'skinpod-p1roll':
      'Dönel kinetik kalkan ve silindirik aerodinamik gövdeyle hız rekoru kırar. Dar geçişlerde tam kontrol sunar.',
  'skinpod-p2roll':
      'P1 serisinin daha güçlü halefi; çift rotorlu ivme ve dönel plazma kesiciyle donanmıştır.',
  'skinpod-p3roll':
      'Roll serisinin zirvesi; triaksiyel gyro ve enerji dönüşüm motoruyla tüm kayıtları aşar.',
  'skinpod-retro':
      'Klasik metal gövde estetiğiyle modern kuantum reaktörünü buluşturan nostaljik efsane.',
  'skinpod-richer':
      'Sınırlı üretim lüks model; elmas kristal sistemi silah gücünü %40 artırır. Galaksinin statü sembolü.',
  'skinpod-warmachine':
      'Çoklu mermi yuvası ve delici kinetik toplarla ağır cephe saldırı platformu. Düşman hatlarını deler.',
};

String podDescriptionById(String? id) =>
    _podDescriptions[id ?? '__default__'] ?? _podDescriptions['__default__']!;

PodSkin podSkinById(String? skinId) {
  if (skinId == null || skinId.isEmpty || skinId == defaultPodSkinId) {
    return PodSkin(
      id: defaultPodSkinId,
      name: defaultPodSkinName,
      assetPath: defaultPodSkinAssetPath,
    );
  }

  return allPodSkins().firstWhere(
    (skin) => skin.id == skinId,
    orElse: () => PodSkin(
      id: defaultPodSkinId,
      name: defaultPodSkinName,
      assetPath: defaultPodSkinAssetPath,
    ),
  );
}

SkinCard createOverflowRewardCard({
  required String cardType,
  required String sourcePrefix,
  Random? random,
}) {
  final rng = random ?? Random();
  final rewardPool = <(String, int)>[
    ('gold', 250),
    ('gold', 400),
    ('stone', 6),
    ('food', 4),
  ];
  final chosenReward = rewardPool[rng.nextInt(rewardPool.length)];
  final rewardType = chosenReward.$1;
  final rewardAmount = chosenReward.$2;

  return SkinCard(
    id: '${sourcePrefix}_${DateTime.now().millisecondsSinceEpoch}_$rewardType',
    podSkinId: 'reward_$rewardType',
    cardType: cardType,
    rewardType: rewardType,
    rewardAmount: rewardAmount,
  );
}

PodSkin previewPodSkinForCard(SkinCard card) {
  if (!card.isRewardCard) {
    return podSkinById(card.podSkinId);
  }

  switch (card.rewardType) {
    case 'gold':
      return PodSkin(
        id: card.podSkinId,
        name: '${card.rewardAmount} Gold',
        assetPath: 'assets/images/level-assets/orange-diamond.png',
      );
    case 'stone':
      return PodSkin(
        id: card.podSkinId,
        name: '${card.rewardAmount} Tas',
        assetPath: 'assets/images/level-assets/blue-diamond.png',
      );
    case 'food':
      return PodSkin(
        id: card.podSkinId,
        name: '${card.rewardAmount} Erzak',
        assetPath: 'assets/images/level-assets/food-icon.png',
      );
    default:
      return PodSkin(
        id: card.podSkinId,
        name: 'Bonus Odul',
        assetPath: 'assets/images/level-assets/box.png',
      );
  }
}
