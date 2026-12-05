// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class AppLocalizationsTr extends AppLocalizations {
  AppLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get title => 'Pod Runners';

  @override
  String get play => 'Oyna';

  @override
  String get settings => 'Ayarlar';

  @override
  String get shop => 'Mağaza';

  @override
  String get coins => 'Jetonlar';

  @override
  String get levels => 'Bölümler';

  @override
  String get ok => 'Tamam';

  @override
  String get cancel => 'İPTAL';

  @override
  String get score => 'Skor';

  @override
  String get level => 'Seviye';

  @override
  String get loading => 'Yükleniyor...';

  @override
  String get reward_applied_message => 'Ödül alındı! (web yedek)';

  @override
  String get tap_to_next => '...devam için dokun';

  @override
  String get shield => 'Kalkan';

  @override
  String get shield_free_message =>
      'Bugün kullanılabilir ücretsiz bir kalkanınız var.';

  @override
  String get get_shield => 'Kalkan Al';

  @override
  String get get_shield_message =>
      'Bugün için tek kullanımlık bir kalkan almak üzere kısa bir reklam izleyecek misiniz?';

  @override
  String get no => 'Hayır';

  @override
  String get watch => 'İzle';

  @override
  String get no_watches_left_title => 'İzleme hakkı kalmadı';

  @override
  String get no_watches_left_message =>
      'Bugün tüm reklam izleme haklarınızı kullandınız. Yarın tekrar gelin.';

  @override
  String get ad_loading_title => 'Reklam yükleniyor';

  @override
  String get ad_loading_message =>
      'Reklam yükleniyor, lütfen biraz sonra tekrar deneyin.';

  @override
  String get ad_unavailable_title => 'Reklam mevcut değil';

  @override
  String get ad_unavailable_message =>
      'Reklam mevcut değil, lütfen daha sonra tekrar deneyin.';

  @override
  String earned_coins(Object coins) {
    return '$coins jeton kazandınız!';
  }

  @override
  String get gold_multiplier_title => 'Altın Katsayısı';

  @override
  String get gold_multiplier_desc =>
      'Her yükseltme altın katsayısını 0.1 artırır. Ödüller çarpılır!';

  @override
  String gold_multiplier_current(Object value) {
    return 'Mevcut katsayı: $value';
  }

  @override
  String ad_watched_summary(Object watched, Object max) {
    return 'Bugün $watched/$max reklam izlendi';
  }

  @override
  String get created_by_prefix => '2026 Yapımcı: ';

  @override
  String version(Object version) {
    return 'Sürüm: $version';
  }

  @override
  String get exit_title => 'Çıkış';

  @override
  String get exit_message => 'Oyundan çıkmak istediğinize emin misiniz?';

  @override
  String get exit_button => 'ÇIKIŞ';

  @override
  String get reset_records_confirm_title => 'Kayıtları Sıfırla';

  @override
  String get reset_records_confirm_message =>
      'Tüm skorlarınız ve verileriniz silinecek. Emin misiniz?';

  @override
  String get reset => 'SIFIRLA';

  @override
  String get reset_done_title => 'Sıfırla';

  @override
  String get reset_done_message => 'Kayıtlar sıfırlandı!';

  @override
  String get sound_effects => 'Ses';

  @override
  String get sound_effects_subtitle => 'Ses aç/kapat';

  @override
  String get vibration => 'Titreşim';

  @override
  String get vibration_subtitle => 'Titreşim aç/kapat';

  @override
  String get select_game => 'Oyunu Seç';

  @override
  String unlocks_at(Object km) {
    return '$km km\'de açılır';
  }

  @override
  String level_label(Object n) {
    return 'Seviye $n';
  }

  @override
  String get shield_granted_snack => 'Bugün için kalkan verildi';

  @override
  String get coin_shop_title => 'Jeton Mağazası';

  @override
  String get purchases_safe =>
      'Tüm satın almalar güvenlidir ve hesabınıza anında teslim edilir.';

  @override
  String get policy_privacy => 'Gizlilik Politikası';

  @override
  String get hot_deal => 'FIRSAT';

  @override
  String get no_ads_week => '1 Hafta Reklamsız';

  @override
  String get purchase_title => 'Satın Alma';

  @override
  String purchase_content_template(Object product, Object price) {
    return 'Uygulama içi satın alma burada uygulanacaktır.\n\nÜrün: $product\nFiyat: $price ₺';
  }

  @override
  String get purchase_successful => 'Satın Alma Başarılı';

  @override
  String received_coins(Object coins) {
    return '$coins jeton aldınız.';
  }

  @override
  String no_ads_until(Object until) {
    return '1 hafta reklam yok. $until tarihine kadar reklamsız deneyimin tadını çıkarın!';
  }

  @override
  String get purchase_simulation_title => 'Satın Al';

  @override
  String get purchase_simulation_message =>
      'Satın alma simülasyonu - Özellik yakında geliyor!';

  @override
  String get confirm => 'Onayla';

  @override
  String get hints_title => 'İpuçları';

  @override
  String get fuel_tutorial_description =>
      'Yakıt tanklarını toplayarak devam edin! Sol taraftaki yakıt çubuğu boşaldığında, uzayda yolculuk sona erer.';

  @override
  String get search_hint => 'Ara... (örn. Jeton, Dokunma)';

  @override
  String get no_results_found => 'Sonuç bulunamadı.';

  @override
  String get section_game_objects => 'Oyun Nesneleri';

  @override
  String get section_player_actions => 'Oyuncu Eylemleri';

  @override
  String get section_goals_scoring => 'Hedefler & Skor';

  @override
  String get section_tips => 'İpuçları';

  @override
  String get obj_coin_title => 'Jeton';

  @override
  String get obj_coin_desc =>
      'Bu jetonları toplayarak toplam jetonunuzu artırın. Yükseltmeler için kullanışlıdır.';

  @override
  String get obj_shield_title => 'Kalkan';

  @override
  String get obj_shield_desc => 'Patlama veya darbeden geçici olarak korur.';

  @override
  String get obj_powerup_title => 'Güçlendirme';

  @override
  String get obj_powerup_desc =>
      'Yavaşlama veya mıknatıs gibi kısa süreli avantajlar sağlar.';

  @override
  String get action_tap_title => 'Dokun';

  @override
  String get action_tap_desc =>
      'Çubuğa kuvvet uygular. Dengeyi korumak için zamanlama önemlidir.';

  @override
  String get action_hold_title => 'Basılı Tut';

  @override
  String get action_hold_desc =>
      'Küçük ayarlamalar için sürekli tork uygulamak için basılı tutun.';

  @override
  String get action_quicktap_title => 'Hızlı Dokunuş';

  @override
  String get action_quicktap_desc =>
      'Ani kaymaları dengelemek veya mikro düzeltmeler yapmak için kullanılır.';

  @override
  String get goal_distance_title => 'Mesafe Hedefi';

  @override
  String get goal_distance_desc => 'Hedef mesafeye ulaşın ve ödüller kazanın.';

  @override
  String get goal_highscore_title => 'En Yüksek Skor';

  @override
  String get goal_highscore_desc =>
      'Önceki en iyinizi geçin ve lider tablosundaki sıralamanızı artırın.';

  @override
  String get tip_stay_calm_title => 'Sakin Olun';

  @override
  String get tip_stay_calm_desc =>
      'Küçük kontrollü dokunuşlar, büyük panik hareketlerinden daha iyidir.';

  @override
  String get tip_watch_heat_title => 'Isıyı Kontrol Et';

  @override
  String get tip_watch_heat_desc =>
      'Isı yüksekken dokunuşları aralıklı yaparak aşırı ısınmayı önleyin.';

  @override
  String get tip_use_rewards_title => 'Ödülleri Kullan';

  @override
  String get tip_use_rewards_desc =>
      'Ekstra, koşuyu bitirmenize yardım ediyorsa reklamları izleyin.';

  @override
  String get missions_title => 'Görevler';

  @override
  String get quest_title_menu => 'Görev';

  @override
  String level_task_label(Object n) {
    return 'Seviye $n';
  }

  @override
  String get task => 'Görev';

  @override
  String get claimed => 'Bitti';

  @override
  String get upgrade_shop_title => 'Yükseltme';

  @override
  String get upgrade_title_menu => 'Yükselt';

  @override
  String get coin_singular => 'Jeton';

  @override
  String upgrade_cost_label(Object cost) {
    return 'Maliyet: $cost Jeton';
  }

  @override
  String get upgrade_description =>
      'Hedefinizi yükseltin, yeni mesafelere ulaşın!';

  @override
  String get maximum_level_title => 'Maksimum Seviye!';

  @override
  String get maximum_level_message =>
      'Tüm hedeflerin kilidini açtınız!\nTebrikler! 🎉';

  @override
  String get insufficient_coins_title => 'Yetersiz Jeton';

  @override
  String get insufficient_coins_message =>
      'Bu yükseltme için yeterli jetonunuz yok. Daha fazla mesafe katederek jeton kazanın!';

  @override
  String get goal_complete_title => '🎉 Hedef Tamamlandı! 🎉';

  @override
  String get km_label => 'km';

  @override
  String get next_goal_label => 'SONRAKİ HEDEF';

  @override
  String get upgrade_goal_button => 'HEDEFİ YÜKSELT';

  @override
  String get play_again => 'TEKRAR OYNA';

  @override
  String get ads_rewarding => 'Reklam ödüllendiriliyor...';

  @override
  String get watch_and_earn_coin => 'İzle & Kazan';

  @override
  String get you_earned_label => 'Kazanılan:';

  @override
  String get processing => 'İşleniyor';

  @override
  String get watch_ads_triple => 'İzle 3x Kazan';

  @override
  String get dangerous_rock => 'Tehlikeli Kaya';

  @override
  String get collectible => 'Toplanabilir';

  @override
  String get collectstones => 'Taşları Topla';

  @override
  String get level_tutorial_description =>
      'Tehlikeli kayalardan kaçının — çarpınca geminin canı azalır, can bitince ilerleyiş sona erer. Yeşil artıyı toplayarak canı doldurabilirsiniz. Başlamadan önce bu ilerleyiş için \"No Danger Rock\" reklamını izleyerek onları kaldırabilirsiniz.';

  @override
  String get got_it => 'ANLADIM!';

  @override
  String get dangerous_rocks_removed_web =>
      'Tehlikeli kayalar kaldırıldı (web yedek)';

  @override
  String get dangerous_rocks_removed =>
      'Bu ilerleyiş için tehlikeli kayalar kaldırıldı!';

  @override
  String get remove_dangerous_rocks => 'Tehlikeli kayaları kaldır';

  @override
  String get watch_ad_remove_rocks =>
      'Tehlikeli kayaları kaldırmak için bir reklam izleyin.';

  @override
  String get watch_remove_rocks_button => 'İzle & Kayaları Kaldır';

  @override
  String get taken_label => 'alındı';

  @override
  String quest_complete_message(Object coins) {
    return 'Görev tamamlandı! +$coins jeton';
  }

  @override
  String get chest_label => 'Sandık';

  @override
  String get chest_reward => 'Sandık ödülü';

  @override
  String get your_meter_label => 'Mesafeniz';

  @override
  String current_speed(Object speed) {
    return 'Mevcut Yakıt: $speed km/s';
  }

  @override
  String next_speed(Object speed) {
    return 'Sonraki seviye: $speed km/s';
  }

  @override
  String get storyInfoDialogTitle => 'Bilgi';

  @override
  String get storyTabTitle => 'Hikaye';

  @override
  String get characterTabTitle => 'Karakterler';

  @override
  String get vehicleTabTitle => 'Araçlar';

  @override
  String get story1Title => 'Aethron Görevi Başlıyor';

  @override
  String get story1 =>
      'İnsanlık 2205 yılında Aethron uzay gemisiyle galaksiler arası yolculuğa başladı.';

  @override
  String get story2Title => 'Hiperuzay Testi';

  @override
  String get story2 =>
      'Uzayda yeni keşifler gerçekleştirmek için hiper uzaya çıkabilen özelliği test etmek istedi.';

  @override
  String get story3Title => 'Kahramanların Görevi';

  @override
  String get story3 =>
      'Ana karakterlerimiz, bu görevde ilk hiper uzay gücü ile keşif gemisini uzayın en uzak diyarlarına taşımak için görevlendirildi.';

  @override
  String get story4Title => 'Fırlatma Sorunları';

  @override
  String get story4 =>
      'Kalkış sırasında beklenmedik sorunlar ortaya çıktı. Hiper uzaya geçildiği sırada motorda patlama meydana geldi.';

  @override
  String get story5Title => 'Acil Kaçış';

  @override
  String get story5 =>
      'Tüm mürettebat ve Aethron 2205 uzayda parçalara ayrılırken Albay Howard ve mürettebat kumandanı Teğmen Clein acil kaçış poduyla canlarını kurtardı.';

  @override
  String get story6Title => 'Bilinmezlikte Hayatta Kalma';

  @override
  String get story6 =>
      'Şimdi bu iki kahraman uzayın karanlık derinliklerinde ne yöne doğru gideceklerdi? Bu hayatta kalma mücadelesinde nelerle karşı karşıya kalacaklardı?';

  @override
  String get character1Title => 'Albay Howard T.';

  @override
  String get character1 =>
      'Görev Ünvanı: Başkomutan – Aethron 2205\nDoğum Yeri: Mars Kolonisi 3, 2162\nEğitim: Güneş Sistemi Askeri Akademisi – Stratejik Komuta ve Derin Uzay Operasyonları\nUzmanlık Alanları: Taktiksel hiperuzay geçişleri, solucan deliği navigasyonu, kriz yönetimi\n\nAlbay Howard T., 35 yılı aşkın görev süresi boyunca hem Dünya hem de dış kolonilerde kritik görevler üstlenmiş, hiperuzay geçiş protokollerinin geliştirilmesinde öncü rol oynamıştır. Sert mizacı ve analitik zekâsıyla tanınan Howard, Aethron 2205’in ilk görevinde gemiyi Andromeda geçişine başarıyla taşıyan komutan olarak ün kazanmıştır. Görev arkadaşları arasında “Demir Yıldız” lakabıyla anılır.';

  @override
  String get character2Title => 'Kumandan Teğmen Cleini';

  @override
  String get character2 =>
      'Görev Ünvanı: Komuta Birimi Lideri – Aethron 2205\nDoğum Yeri: Europa Araştırma Üssü, 2178\nEğitim: Galaktik Komuta Enstitüsü – Veri Tabanlı Karar Sistemleri ve Uzay Psikolojisi\nUzmanlık Alanları: Komuta arayüz sistemleri, mürettebat koordinasyonu, yapay zeka destekli görev planlama\n\nCleini, genç yaşına rağmen üstün performansıyla dikkat çeken bir liderdir. Komuta birimi içinde hem teknik hem insani koordinasyonu sağlayan Cleini, Aethron 2205’in iç sistem entegrasyonlarını yeniden yapılandırarak geminin görev verimliliğini %28 artırmıştır. Empatik liderliği ve yüksek sezgisel zekâsı sayesinde mürettebatın moralini yüksek tutmayı başaran Cleini, “Sessiz Yıldız” olarak anılır.';

  @override
  String get character3Title => 'GregoryAi – Yapay Zekâ Modülü';

  @override
  String get character3 =>
      'GregoryAi – Gelişmiş Kuantum Yapay Zekâ Modülü\nAktivasyon Yılı: 2195\nModel: GREGORY-AI v7.4\nAna Görev: Mürettebat desteği, veri analizi, kriz yönetimi, etik danışmanlık\nEntegrasyon: Aethron 2205 Ana Komuta Sistemi ve Kaçış Podları\n\nGregoryAi, Aethron 2205’in tüm operasyonel süreçlerinde aktif rol alan, insan benzeri empati algoritmaları ve yüksek sezgisel analiz yetenekleriyle donatılmış bir yapay zekâdır. Mürettebatın psikolojik durumunu sürekli izler, görev sırasında ortaya çıkan beklenmedik durumlara anında çözüm önerileri sunar. GregoryAi, etik protokollere bağlılığı ve mizahi yanıtlarıyla ekibin moralini yüksek tutar. Ayrıca, geminin veri akışını optimize eder, bilimsel araştırmalarda hipotez üretimi ve sonuç değerlendirmesi yapar. Kriz anlarında, komuta birimine alternatif senaryolar ve risk analizleri sunarak karar süreçlerini hızlandırır. GregoryAi, mürettebat tarafından “Dijital Dost” olarak anılır ve Aethron 2205’in başarısında vazgeçilmez bir rol oynar.';

  @override
  String get vehicle1Title => 'Kaçış Podu – EP-9 VIREX Shelter';

  @override
  String get vehicle1 =>
      'Kaçış Podu – Model EP-9 “VIREX Shelter”\nÜretim Yılı: 2197\nKapasite: 6 kişi\nGörev Tanımı: Acil tahliye, kısa süreli yaşam desteği, otomatik sinyal gönderimi\nYapay Zeka Modülü: VIREX-Lite 3.2\nEnerji Sistemi: Mikro iyon çekirdek + yedek batarya hücreleri\nİletişim: Kuantum sinyal yayıcı + düşük frekanslı acil durum vericisi\n\nEP-9 “VIREX Shelter” modeli, Aethron 2205 gemisinin acil durum protokolüne entegre edilmiş yüksek güvenlikli kaçış podudur. Pod, gemi gövdesinin alt bölümünde yer alır ve otomatik ayrılma sistemine sahiptir. Her pod, mürettebatın hayatta kalma ihtiyacını 72 saat boyunca karşılayabilecek oksijen, su ve enerji rezervleriyle donatılmıştır. Podun içi, dar alan optimizasyonuyla tasarlanmış olup, her koltuk ayrı bir biyometrik kimlik doğrulama sistemine sahiptir. VIREX-Lite yapay zekâ modülü, tahliye sonrası rota belirleme, sinyal gönderimi ve mürettebatın sağlık takibini üstlenir. Podun dış yüzeyi, elektromanyetik parazitlere karşı yalıtımlı ve düşük radar izli karbon alaşımıyla kaplıdır. EP-9, sadece bir kaçış aracı değil; aynı zamanda mürettebatın hayatta kalma şansını artıran bir mikro komuta birimidir. Aethron 2205’in her görevinde, kaçış podları düzenli olarak test edilir ve güncellenir.';

  @override
  String get vehicle2Title => 'Aethron 2205 – Yıldızlararası Atılım';

  @override
  String get vehicle2 =>
      'Aethron 2205 – İnsanlığın Yıldızlararası Atılımı\nİnşa Yılı: 2198\nÜretim Yeri: Titan Yörünge Tersaneleri\nGörev Tanımı: Derin uzay keşfi, diplomatik temas, hiperuzay geçiş operasyonları, acil müdahale\nKomuta Kadrosu: Albay Howard T. (Başkomutan), Kumandan Asteğmen Cleini (Komuta Birimi Lideri)\n\nAethron 2205, insanlığın yıldızlararası yolculuğunda dönüm noktası kabul edilen bir gemidir. Çift çekirdekli solucan geçidi jeneratörü sayesinde uzay-zaman dokusunu bükerek anlık geçişler yapabilen bu gemi, aynı zamanda foton itici sistemleriyle uzun menzilli seyir kabiliyetine sahiptir. Gövdesi karbon-titan alaşımıyla güçlendirilmiş, elektromanyetik kalkanlarla korunmaktadır. Geminin iç sistemleri, VIREX-9 kuantum komuta çekirdeğiyle entegre çalışır. Bu yapay zekâ, olasılık hesapları ve stratejik önerilerle komutanlara destek sağlar. 120 kişilik mürettebat, modüler yaşam alanları ve bilimsel laboratuvarlarla donatılmış gemide görev yapar. Aethron 2205’in ilk görevi, Andromeda geçiş hattında keşfedilen bilinmeyen sinyalleri araştırmak ve olası diplomatik temasları başlatmaktır. Bu görevde gemi, sadece bir keşif aracı değil, aynı zamanda insanlığın galaktik temsilcisi olarak hareket etmektedir.';

  @override
  String get upgrade_speed_title => 'Yakıt Deposu';

  @override
  String get reward => 'Reward';

  @override
  String get shield_used_title => 'Kalkan kullanıldı';

  @override
  String get shield_used_message =>
      'Kalkanınız kullanıldı! Bir sonraki kalkanınız için tekrar reklam izleyebilirsiniz.';

  @override
  String get refuel_offer_title => '⛽ Yakıt Azalıyor!';

  @override
  String get refuel_offer_desc => 'Yakıtını satın alarak yolculuğuna devam et!';

  @override
  String get refuel_buy => 'Doldur 🛢️';

  @override
  String get refuel_decline => 'Hayır, devam et';

  @override
  String refuel_balance(int gold) {
    return 'Bakiye: $gold 💰';
  }

  @override
  String get upgrade_speed_desc =>
      'Pod\'un yakıt kapasitesini artırır. Daha uzun mesafeler kat etmeyi ve daha verimli enerji kullanımını sağlar.';

  @override
  String get upgrade_speed_desc_long =>
      'Yakıt yükseltmesi, pod\'un daha fazla yakıt depolamasını sağlar. Böylece daha uzun mesafeler kat etmek ve manevraları daha verimli gerçekleştirmek mümkün olur.';

  @override
  String get chest_shop_section => 'Sandıklar';

  @override
  String get chest_free_title => 'Günlük Ücretsiz Sandık';

  @override
  String get chest_free_subtitle => 'Her gün 1 kez ücretsiz aç!';

  @override
  String get chest_free_claimed => 'Yarın tekrar gel';

  @override
  String get chest_free_open => 'Ücretsiz Aç';

  @override
  String get chest_ad_title => 'Reklam Sandığı';

  @override
  String get chest_ad_subtitle => 'Reklam izleyerek aç!';

  @override
  String get chest_ad_claimed => 'Yarın tekrar gel';

  @override
  String get chest_ad_open => 'Reklam İzle';

  @override
  String get chest_coin_title => 'Jeton Sandığı';

  @override
  String get chest_coin_subtitle => 'Daha fazla jeton kazan!';

  @override
  String chest_coin_open(Object cost) {
    return '$cost Jetonla Aç';
  }

  @override
  String get chest_premium_title => 'Premium Sandık';

  @override
  String get chest_premium_subtitle => 'En değerli ödüller bu sandıkta!';

  @override
  String get chest_opened_title => 'Sandık Açıldı!';

  @override
  String chest_opened_message(Object coins) {
    return '$coins altın kazandınız!';
  }
}
