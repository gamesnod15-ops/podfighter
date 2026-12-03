import 'dart:async';
import 'package:flutter/foundation.dart';
import 'storage_service.dart';

/// Singleton — can sayısını ve geri sayımı reaktif tutar.
class LivesService {
  LivesService._();
  static final LivesService instance = LivesService._();

  final ValueNotifier<int> lives = ValueNotifier(StorageService.livesMax);
  final ValueNotifier<int> msUntilNext = ValueNotifier(0);

  Timer? _ticker;
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) {
      await _refresh();
      return;
    }
    _initialized = true;
    await _refresh();
    // Saniyede bir geri sayımı güncelle
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  Future<void> _refresh() async {
    final count = await StorageService.getLivesWithRegen();
    final ms = await StorageService.msUntilNextLife();
    lives.value = count;
    msUntilNext.value = ms;
  }

  void _tick() async {
    final currentMs = msUntilNext.value;
    if (lives.value >= StorageService.livesMax) {
      msUntilNext.value = 0;
      return;
    }
    if (currentMs <= 1000) {
      // Üretim gerçekleşti – storage'dan tekrar hesapla
      await _refresh();
    } else {
      msUntilNext.value = currentMs - 1000;
    }
  }

  /// Oyun başlamadan önce çağrılır. Başarılı ise true döner.
  Future<bool> tryConsumeLife() async {
    final current = await StorageService.getLivesWithRegen();
    if (current <= 0) return false;
    final remaining = await StorageService.consumeLife();
    lives.value = remaining;
    final ms = await StorageService.msUntilNextLife();
    msUntilNext.value = ms;
    return true;
  }

  /// Reklam ödülü ile 1 can ekle.
  Future<void> addLifeFromAd() async {
    final newCount = await StorageService.addLife(1);
    final ms = await StorageService.msUntilNextLife();
    lives.value = newCount;
    msUntilNext.value = ms;
  }

  void dispose() {
    _ticker?.cancel();
    _ticker = null;
    _initialized = false;
  }
}
