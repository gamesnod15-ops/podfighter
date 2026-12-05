// === GALAKTİK SEKTÖR SİSTEMİ ===
// Oyunun ana amacını oluşturan 6 sektörlük yolculuk tanımları.
// Her sektör bir gezegendir; Galaktik Yolculuk haritasında
// assets/images/galactic-journey/planet_<index+1>.png ile çizilir.

class SectorDefinition {
  final int index; // 0-5 (sıra)
  final String name; // Gezegen (sektör) adı
  final String constellationName; // Gezegen türü (Türkçe), ör. "Gaz Devi"
  final String constellationNameEn; // Gezegen türü (İngilizce)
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
    name: 'Kryos',
    constellationName: 'Buzul Gezegeni',
    constellationNameEn: 'Ice World',
    lore:
        'Donmuş okyanuslarıyla Kryos kaçışın ilk durağı. Buz fırtınalarını aşıp yörüngeden çık.',
    storyFragment:
        "POD sistemleri kararlı. Kryos'un buz halkalarını geride bıraktık. Sensörler pas rengi bir gezegenden sinyal yakaladı: Ferrum...",
    targetKm: 200,
    coinReward: 500,
    givesRareSkinCard: false,
    rewardDescription: '500 Coin',
  ),
  SectorDefinition(
    index: 1,
    name: 'Ferrum',
    constellationName: 'Pas Çölü Gezegeni',
    constellationNameEn: 'Rust Desert World',
    lore:
        "Demir tozuyla kaplı Ferrum'un kum fırtınaları, yörüngedeki asteroitleri üstüne savuruyor.",
    storyFragment:
        "Ferrum'un toz bulutlarından çıktık. POD enerji kapasitesi %63. Mor ışıklı Vespera'dan gelen sinyal güçleniyor...",
    targetKm: 500,
    coinReward: 1200,
    givesRareSkinCard: false,
    rewardDescription: '1.200 Coin',
  ),
  SectorDefinition(
    index: 2,
    name: 'Vespera',
    constellationName: 'Kristal Kraterli Gezegen',
    constellationNameEn: 'Crystal Crater World',
    lore:
        'Mor kristallerle dolu kraterleriyle Vespera, asteroit yoğunluğunun en yüksek olduğu bölge.',
    storyFragment:
        "Vespera'nın kristal kraterlerini atlattık! Sinyal netleşti: güvenli koloni Jovara yönünde. Ama önce Thalassa'yı aşmak gerekiyor...",
    targetKm: 1000,
    coinReward: 2500,
    givesRareSkinCard: true,
    rewardDescription: '2.500 Coin + Nadir Kart',
  ),
  SectorDefinition(
    index: 3,
    name: 'Thalassa',
    constellationName: 'Okyanus Gezegeni',
    constellationNameEn: 'Ocean World',
    lore:
        'Sonsuz okyanuslarla kaplı Thalassa. Güneş sistemini yok eden dalga buradan yayıldı.',
    storyFragment:
        "Thalassa'yı geçtik. POD sistemleri hasar gördü ama dayanıklı. Pyron'un lav ışıltısı görünümde — son iki sektör kaldı.",
    targetKm: 2500,
    coinReward: 5000,
    givesRareSkinCard: false,
    rewardDescription: '5.000 Coin',
  ),
  SectorDefinition(
    index: 4,
    name: 'Pyron',
    constellationName: 'Lav Gezegeni',
    constellationNameEn: 'Lava World',
    lore:
        'Yüzeyi lav nehirleriyle yarılmış Pyron. Buraya ulaştıysan galaksi seni çoktan fark etti.',
    storyFragment:
        "Pyron'un ateş kuşağını geçtik! Jovara'nın dev bulut bantları gözlerimizi dolduruyor. Güvenli koloni sinyali maksimum güçte. Son sprint...",
    targetKm: 4000,
    coinReward: 8000,
    givesRareSkinCard: true,
    rewardDescription: '8.000 Coin + Nadir Kart',
  ),
  SectorDefinition(
    index: 5,
    name: 'Jovara',
    constellationName: 'Gaz Devi',
    constellationNameEn: 'Gas Giant',
    lore:
        'Galaksinin sınırındaki dev Jovara, bilinmeyen kaynaklarla dolu. Güvenli bölge seni bekliyor.',
    storyFragment:
        "KAÇIŞ TAMAMLANDI. Jovara'nın yörüngesindeki koloni sizi kabul etti. Güneş sisteminin tarihi POD günlüklerinde sonsuza kadar yaşayacak.",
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
