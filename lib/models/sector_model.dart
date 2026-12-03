// === GALAKTİK SEKTÖR SİSTEMİ ===
// Oyunun ana amacını oluşturan 6 sektörlük yolculuk tanımları.
// Takımyıldızları level_starmap.dart'taki ile birebir eşleşir.

class SectorDefinition {
  final int index; // 0-5 (sıra)
  final String name; // Türkçe sektör adı
  final String constellationName; // Takımyıldızı adı (Türkçe)
  final String constellationNameEn; // İngilizce (starmap ile eşleşir)
  final String lore; // Story/atmosfer metni
  final String storyFragment; // Sektör tamamlanınca açılan hikaye parçası
  final double targetKm; // Kümülatif km hedefi (tüm runların toplamı)
  final double coinReward; // Tamamlanınca kazanılan coin
  final bool givesRareSkinCard; // Nadir kart mı?
  final String rewardDescription; // Ödül açıklaması

  const SectorDefinition({
    required this.index,
    required this.name,
    required this.constellationName,
    required this.constellationNameEn,
    required this.lore,
    required this.storyFragment,
    required this.targetKm,
    required this.coinReward,
    required this.givesRareSkinCard,
    required this.rewardDescription,
  });
}

/// Sektörler sırayla kümülatif mesafe biriktirilerek tamamlanır.
/// targetKm, tüm oyun boyunca kat edilen TOPLAM km mesafesidir.
final List<SectorDefinition> allSectors = const [
  SectorDefinition(
    index: 0,
    name: 'Orion Kuşağı',
    constellationName: 'Orion',
    constellationNameEn: 'Orion',
    lore:
        'Büyük avcı Orion\'ın bölgesini aşmalısın. '
        'Güneş sistemin yok oldu — ilk kaçış adımın başlıyor.',
    storyFragment:
        'POD sistemleri kararlı duruyor. Orion nebülasının ötesine geçtik. '
        'Sensörler yeni bir yıldız ışığı yakaladı: Cassiopeia\'dan bir sinyal...',
    targetKm: 200,
    coinReward: 500,
    givesRareSkinCard: false,
    rewardDescription: '500 Coin',
  ),
  SectorDefinition(
    index: 1,
    name: 'Büyük Ayı Kolu',
    constellationName: 'Büyük Ayı',
    constellationNameEn: 'Ursa Major',
    lore:
        'Zeus\'un Callisto\'ya dönüştürdüğü kadının ruhunu taşıyan bu galaktik kol, '
        'yolcuları kayalık asteroid kuşağıyla sınıyor.',
    storyFragment:
        'Büyük Ayı\'nın gravitasyonel çekimini geride bıraktık. '
        'POD enerji kapasitesi %63. Cassiopeia sinyali güçleniyor...',
    targetKm: 500,
    coinReward: 1200,
    givesRareSkinCard: false,
    rewardDescription: '1.200 Coin',
  ),
  SectorDefinition(
    index: 2,
    name: 'Cassiopeia Geçidi',
    constellationName: 'Cassiopeia',
    constellationNameEn: 'Cassiopeia',
    lore:
        'Kibirli Kraliçe\'nin W biçimli tahtı bu bölgeyi işaret ediyor. '
        'Asteroid yoğunluğu maksimumda. Odaklan.',
    storyFragment:
        'Cassiopeia geçidini atlattık! Sinyal netleşti: güvenli bölge '
        'Yay takımyıldızı yönünde. Ama önce Akrep\'i aşmak gerekiyor...',
    targetKm: 1000,
    coinReward: 2500,
    givesRareSkinCard: true,
    rewardDescription: '2.500 Coin + Nadir Kart',
  ),
  SectorDefinition(
    index: 3,
    name: 'Akrep Yolu',
    constellationName: 'Akrep',
    constellationNameEn: 'Scorpius',
    lore:
        'Artemis\'in akrebinin kuyruğu bu koridoru patrolluyor. '
        'Güneş sistemini yok eden güç buradan yayıldı.',
    storyFragment:
        'Akrep Yolu\'nu geçtik. POD sistemleri hasar gördü ama dayanıklı. '
        'Kartal Kapısı görünümde — son iki sektör kaldı.',
    targetKm: 2500,
    coinReward: 5000,
    givesRareSkinCard: false,
    rewardDescription: '5.000 Coin',
  ),
  SectorDefinition(
    index: 4,
    name: 'Kartal Kapısı',
    constellationName: 'Kartal',
    constellationNameEn: 'Aquila',
    lore:
        'Zeus\'un kartalı bu kapıyı korur. Eğer buraya ulaştıysan, '
        'Olympos\'un bile seni gördüğü demektir.',
    storyFragment:
        'Kartal Kapısı\'nı geçtik! Yay Burcu\'nun ışığı gözlerimizi dolduruyor. '
        'Güvenli koloni sinyali maksimum güçte. Son sprint...',
    targetKm: 4000,
    coinReward: 8000,
    givesRareSkinCard: true,
    rewardDescription: '8.000 Coin + Nadir Kart',
  ),
  SectorDefinition(
    index: 5,
    name: 'Yay\'ın Ucu',
    constellationName: 'Yay',
    constellationNameEn: 'Sagittarius',
    lore:
        'Centaurus Chiron\'un oku daima kuzey yıldızına yönelir. '
        'Bu senin son durağın — güvenli bölge seni bekliyor.',
    storyFragment:
        'KAÇIŞ TAMAMLANDI. Yay takımyıldızının ötesindeki koloni sizi kabul etti. '
        'Güneş sisteminin tarihi POD günlüklerinde sonsuza kadar yaşayacak.',
    targetKm: 6000,
    coinReward: 15000,
    givesRareSkinCard: true,
    rewardDescription: '15.000 Coin + Efsane Kart + "Kaçış" Skini',
  ),
];

/// Bir sektörün km hedefine göre hangi sektörde (0-5) olduğunu döner.
/// Hiçbir sektör başlanmamışsa -1 döner.
int getActiveSectorIndex(double kumulatifKm) {
  for (int i = allSectors.length - 1; i >= 0; i--) {
    if (i == 0) return 0;
    final prev = allSectors[i - 1].targetKm;
    if (kumulatifKm >= prev) return i;
  }
  return 0;
}

/// Verilen sektördeki ilerleme yüzdesi (0.0 - 1.0)
double getSectorProgress(double kumulatifKm, int sectorIndex) {
  final sector = allSectors[sectorIndex];
  final startKm = sectorIndex == 0 ? 0.0 : allSectors[sectorIndex - 1].targetKm;
  final rangeKm = sector.targetKm - startKm;
  final progress = (kumulatifKm - startKm) / rangeKm;
  return progress.clamp(0.0, 1.0);
}
