import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:games_services/games_services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Google Play Games Saved Games ile bulut kaydı.
///
/// Oyunun tüm yerel kaydı (SharedPreferences) tek bir JSON anlık görüntüsü
/// olarak oyuncunun Play Games hesabına yazılır. Oyun silinip yeniden
/// yüklendiğinde, açılışta bu kayıt geri yüklenir.
///
/// Kural: buluttaki kayıt, bu cihazın en son yüklediği kayıttan daha yeniyse
/// (ya da cihazda hiç senkron bilgisi yoksa) bulut kaydı yüklenir; aksi halde
/// cihazdaki kayıt buluta yazılır.
class CloudSaveService with WidgetsBindingObserver {
  CloudSaveService._();
  static final CloudSaveService instance = CloudSaveService._();

  static const String _snapshotName = 'pod_fighter_main';
  static const int _formatVersion = 1;

  /// Sadece bu cihaza ait, buluta gönderilmeyen anahtarlar.
  static const String _lastSyncedAtKey = 'cloudSave.lastSyncedAt';
  static const Set<String> _localOnlyKeys = {_lastSyncedAtKey};

  bool _signedIn = false;
  bool _initialized = false;
  bool _saving = false;
  bool _saveAgain = false;
  Timer? _debounce;
  Timer? _periodic;
  String? _lastUploadedData;

  bool get _supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Açılışta, oyun verisi okunmadan önce çağrılır. Hiçbir durumda hata
  /// fırlatmaz; bulut erişilemezse oyun yerel kayıtla devam eder.
  Future<void> initAndSync({
    Duration timeout = const Duration(seconds: 8),
  }) async {
    if (!_supported || _initialized) return;
    _initialized = true;
    WidgetsBinding.instance.addObserver(this);
    try {
      await _syncOnStart().timeout(timeout);
    } catch (e) {
      debugPrint('[CloudSave] Açılış senkronu atlandı: $e');
    }
    // Oyun açıkken birkaç dakikada bir, sadece kayıt değiştiyse gönder.
    _periodic ??= Timer.periodic(
      const Duration(minutes: 2),
      (_) => unawaited(saveNow()),
    );
  }

  Future<void> _syncOnStart() async {
    if (!await _playGamesReady()) {
      debugPrint(
        '[CloudSave] Play Games yapılandırılmamış, bulut kaydı kapalı',
      );
      return;
    }
    _signedIn = await _ensureSignedIn();
    if (!_signedIn) return;

    final prefs = await SharedPreferences.getInstance();
    final cloud = await _loadCloud();
    final lastSyncedAt = prefs.getInt(_lastSyncedAtKey);

    if (cloud != null) {
      final cloudSavedAt = (cloud['savedAt'] as num?)?.toInt() ?? 0;
      if (lastSyncedAt == null || cloudSavedAt > lastSyncedAt) {
        await _restore(prefs, cloud);
        await prefs.setInt(_lastSyncedAtKey, cloudSavedAt);
        _lastUploadedData = jsonEncode(_collect(prefs));
        debugPrint('[CloudSave] Bulut kaydı yüklendi ($cloudSavedAt)');
        return;
      }
    }
    // Bulutta kayıt yok ya da cihazdaki kayıt daha güncel: buluta yaz.
    await saveNow();
  }

  /// Android tarafı Play Games SDK'yı başlatabildiyse true (proje kimliği
  /// games_ids.xml'de ayarlı olmalı).
  Future<bool> _playGamesReady() async {
    try {
      const channel = MethodChannel('pod_fighter/cloud_save');
      return await channel.invokeMethod<bool>('isPlayGamesReady') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> _ensureSignedIn() async {
    try {
      if (await GameAuth.isSignedIn) return true;
      await GameAuth.signIn();
      return await GameAuth.isSignedIn;
    } catch (e) {
      debugPrint('[CloudSave] Play Games girişi yok: $e');
      return false;
    }
  }

  Future<Map<String, dynamic>?> _loadCloud() async {
    // Olmayan bir kaydı açmak hata verdiği için önce listeden kontrol et.
    final games = await SaveGame.getSavedGames(forceRefresh: true);
    final exists = games?.any((g) => g.name == _snapshotName) ?? false;
    if (!exists) return null;
    final raw = await SaveGame.loadGame(name: _snapshotName);
    if (raw == null || raw.isEmpty) return null;
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) return null;
    if ((decoded['v'] as num?)?.toInt() != _formatVersion) return null;
    return decoded;
  }

  Future<void> _restore(
    SharedPreferences prefs,
    Map<String, dynamic> cloud,
  ) async {
    final data = cloud['data'];
    if (data is! Map<String, dynamic>) return;

    // Buluttaki kayıtta olmayan eski yerel anahtarları temizle ki iki kayıt
    // birbirine karışmasın.
    for (final key in prefs.getKeys().toList()) {
      if (_localOnlyKeys.contains(key)) continue;
      if (!data.containsKey(key)) await prefs.remove(key);
    }

    for (final entry in data.entries) {
      if (_localOnlyKeys.contains(entry.key)) continue;
      final item = entry.value;
      if (item is! Map) continue;
      final type = item['t'];
      final value = item['v'];
      switch (type) {
        case 'i':
          await prefs.setInt(entry.key, (value as num).toInt());
        case 'd':
          await prefs.setDouble(entry.key, (value as num).toDouble());
        case 'b':
          await prefs.setBool(entry.key, value as bool);
        case 's':
          await prefs.setString(entry.key, value as String);
        case 'l':
          await prefs.setStringList(
            entry.key,
            (value as List).map((e) => e.toString()).toList(),
          );
      }
    }
  }

  Map<String, dynamic> _collect(SharedPreferences prefs) {
    final data = <String, dynamic>{};
    for (final key in prefs.getKeys().toList()..sort()) {
      if (_localOnlyKeys.contains(key)) continue;
      final value = prefs.get(key);
      if (value is int) {
        data[key] = {'t': 'i', 'v': value};
      } else if (value is double) {
        data[key] = {'t': 'd', 'v': value};
      } else if (value is bool) {
        data[key] = {'t': 'b', 'v': value};
      } else if (value is String) {
        data[key] = {'t': 's', 'v': value};
      } else if (value is List) {
        data[key] = {'t': 'l', 'v': value.map((e) => e.toString()).toList()};
      }
    }
    return data;
  }

  /// Önemli anlardan sonra (satın alma, oyun sonu) çağrılır. Art arda gelen
  /// çağrıları birleştirir.
  void saveSoon() {
    if (!_supported || !_signedIn) return;
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 2), saveNow);
  }

  /// Yerel kaydın tamamını hemen buluta yazar.
  Future<void> saveNow() async {
    if (!_supported || !_signedIn) return;
    _debounce?.cancel();
    if (_saving) {
      _saveAgain = true;
      return;
    }
    _saving = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = _collect(prefs);
      final dataJson = jsonEncode(data);
      if (dataJson == _lastUploadedData) return; // Değişiklik yok.
      final savedAt = DateTime.now().millisecondsSinceEpoch;
      final payload = jsonEncode({
        'v': _formatVersion,
        'savedAt': savedAt,
        'data': data,
      });
      await SaveGame.saveGame(data: payload, name: _snapshotName);
      await prefs.setInt(_lastSyncedAtKey, savedAt);
      _lastUploadedData = dataJson;
      debugPrint('[CloudSave] Buluta kaydedildi ($savedAt)');
    } catch (e) {
      debugPrint('[CloudSave] Buluta kaydetme başarısız: $e');
    } finally {
      _saving = false;
      if (_saveAgain) {
        _saveAgain = false;
        unawaited(saveNow());
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Oyuncu uygulamadan çıkarken veya arka plana alırken kaydı gönder.
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      unawaited(saveNow());
    }
  }
}
