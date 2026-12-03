# 🎮 Sonsuz Denge - Reklam Entegrasyonu

## ✅ Yapılanlar

### 1. AdMob Paketi Kurulumu
- ✅ `google_mobile_ads: ^5.1.0` eklendi
- ✅ `flutter pub get` çalıştırıldı

### 2. Ad Helper Sınıfı
- ✅ `lib/ad_helper.dart` oluşturuldu
- ✅ Test reklam ID'leri eklendi (Android & iOS)
- ✅ `AdManager` sınıfı hazır:
  - Interstitial Ad yükleme/gösterme
  - Rewarded Ad yükleme/gösterme
  - Otomatik yeniden yükleme

### 3. Android Konfigürasyonu
- ✅ `AndroidManifest.xml` güncellendi
- ✅ İnternet izinleri eklendi
- ✅ AdMob App ID eklendi (TEST ID)

### 4. iOS Konfigürasyonu
- ✅ `Info.plist` güncellendi
- ✅ AdMob App ID eklendi (TEST ID)
- ✅ App Tracking Transparency metni eklendi

### 5. Oyun Entegrasyonu
- ✅ `main.dart` güncellendi
- ✅ `MobileAds.instance.initialize()` eklendi
- ✅ `AdManager` entegre edildi
- ✅ Interstitial Ad: Oyun bittiğinde gösteriliyor
- ✅ Rewarded Ad: 3 farklı ödül seçeneği ile gösteriliyor

## 📱 Test Etme

### Emulatör/Gerçek Cihazda Test
```bash
flutter run
```

**Test Senaryoları:**
1. Oyunu oynayın ve çubuğun düşmesini bekleyin
2. ➡️ Interstitial reklam otomatik gösterilecek
3. Oyun bittiğinde "Devam Et (Reklam)" butonuna tıklayın
4. ➡️ 3 ödül seçeneğinden birini seçin
5. ➡️ Rewarded reklam gösterilecek
6. Reklam bittikten sonra seçtiğiniz avantaj aktif olacak

### Debug Logları
Konsol çıktısında şunları göreceksiniz:
```
[REKLAM] Interstitial kapandı
[ÖDÜL] wind avantajı kullanıldı
```

## 🚀 Gerçek Yayına Alma

### 1. AdMob Hesabı Oluşturun
- https://admob.google.com adresine gidin
- Yeni hesap oluşturun
- Uygulama ekleyin (Android ve/veya iOS)

### 2. Reklam Birimleri Oluşturun
- **Interstitial Ad** birimi oluşturun
- **Rewarded Ad** birimi oluşturun
- ID'leri kopyalayın (örnek: `ca-app-pub-XXXXXXXXXXXXXXXX/YYYYYYYYYY`)

### 3. Kod Güncellemeleri

**`lib/ad_helper.dart` - TEST ID'leri DEĞİŞTİRİN:**
```dart
static String get interstitialAdUnitId {
  if (Platform.isAndroid) {
    return 'ca-app-pub-XXXXXXXXXXXXXXXX/YYYYYYYYYY'; // GERÇEK ANDROID ID
  } else if (Platform.isIOS) {
    return 'ca-app-pub-XXXXXXXXXXXXXXXX/ZZZZZZZZZZ'; // GERÇEK iOS ID
  }
}

static String get rewardedAdUnitId {
  if (Platform.isAndroid) {
    return 'ca-app-pub-XXXXXXXXXXXXXXXX/AAAAAAAAAA'; // GERÇEK ANDROID ID
  } else if (Platform.isIOS) {
    return 'ca-app-pub-XXXXXXXXXXXXXXXX/BBBBBBBBBB'; // GERÇEK iOS ID
  }
}
```

**`android/app/src/main/AndroidManifest.xml` - App ID DEĞİŞTİRİN:**
```xml
<meta-data
    android:name="com.google.android.gms.ads.APPLICATION_ID"
    android:value="ca-app-pub-XXXXXXXXXXXXXXXX~YYYYYYYYYY"/>
```

**`ios/Runner/Info.plist` - App ID DEĞİŞTİRİN:**
```xml
<key>GADApplicationIdentifier</key>
<string>ca-app-pub-XXXXXXXXXXXXXXXX~ZZZZZZZZZZ</string>
```

### 4. Test Modu Kapatma
Yukarıdaki değişiklikleri yaptıktan sonra uygulamayı yeniden derleyin:
```bash
flutter clean
flutter pub get
flutter run --release
```

## 🎯 Reklam Stratejisi

### Interstitial Ad (Tam Ekran)
- **Ne Zaman:** Oyun bittiğinde
- **Sıklık:** Her oyun sonunda
- **Amaç:** Ana gelir kaynağı

### Rewarded Ad (Ödüllü)
- **Ne Zaman:** Oyuncu "Devam Et" diyince
- **Ödüller:**
  - 🌪️ Rüzgarı 5sn kapat
  - ⚖️ Açıyı %50 düzelt
  - 🛡️ 3sn koruma kalkanı
- **Amaç:** Kullanıcı bağlılığı artırma

## ⚠️ Önemli Notlar

1. **Test ID'leri ile yayına çıkmayın!** AdMob hesabınız yasaklanabilir.
2. **Gerçek reklamlar görünmeyebilir:** AdMob onay süreci 1-2 gün sürebilir.
3. **eCPM düşük olabilir:** İlk günlerde reklam doluluk oranı düşük olabilir.
4. **iOS için:** App Store'da yayınlamadan önce `NSUserTrackingUsageDescription` metnini özelleştirin.

## 📊 Gelir Tahmini

| Günlük Kullanıcı | Ortalama Oyun | Interstitial | Rewarded | Aylık Gelir (Tahmini) |
|------------------|---------------|--------------|----------|------------------------|
| 100              | 20            | 2,000        | 200      | $50-150               |
| 1,000            | 20            | 20,000       | 2,000    | $500-1,500            |
| 10,000           | 20            | 200,000      | 20,000   | $5,000-15,000         |

*Not: Gerçek gelir coğrafya, reklam kalitesi ve CTR'ye göre değişir.*

## 🐛 Sorun Giderme

### "Ad failed to load" Hatası
- İnternet bağlantısını kontrol edin
- Test ID'lerini doğrulayın
- `flutter clean && flutter pub get` çalıştırın

### Reklamlar Gösterilmiyor
- Gerçek cihazda test edin (emülatör sorunlu olabilir)
- AdMob hesabınızın aktif olduğundan emin olun
- Uygulamanın AdMob panelinde onaylandığını kontrol edin

### iOS Build Hatası
- `ios/Podfile.lock` dosyasını silin
- `cd ios && pod install` çalıştırın

## 📞 Destek

Sorun yaşarsanız:
1. [AdMob Dokümantasyonu](https://developers.google.com/admob/flutter/quick-start)
2. [GitHub Issues](https://github.com/googleads/googleads-mobile-flutter/issues)
