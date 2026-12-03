import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  static const String defaultPlayerName = 'Uzay Pilotu';
  // === SKIN SİSTEMİ ===
  static Future<List<Map<String, dynamic>>> getSkinCardsRaw() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList('skinCards') ?? [];
    return Future.wait(
      list.map(
        (e) async => Map<String, dynamic>.from(await compute(_decodeJson, e)),
      ),
    );
  }

  static Future<void> addSkinCard(Map<String, dynamic> skinCard) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList('skinCards') ?? [];
    list.add(await compute(_encodeJson, skinCard));
    await prefs.setStringList('skinCards', list);
  }

  static Future<void> updateSkinCard(Map<String, dynamic> skinCard) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList('skinCards') ?? [];
    int idx = -1;
    for (int i = 0; i < list.length; i++) {
      final decoded = Map<String, dynamic>.from(
        await compute(_decodeJson, list[i]),
      );
      if (decoded['id'] == skinCard['id']) {
        idx = i;
        break;
      }
    }
    if (idx >= 0) {
      list[idx] = await compute(_encodeJson, skinCard);
      await prefs.setStringList('skinCards', list);
    }
  }

  static Future<List<String>> getOwnedPodSkins() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList('ownedPodSkins') ?? [];
  }

  static Future<void> addPodSkin(String skinId) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList('ownedPodSkins') ?? [];
    if (!list.contains(skinId)) {
      list.add(skinId);
      await prefs.setStringList('ownedPodSkins', list);
    }
  }

  static Future<void> removeSkinCard(String cardId) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList('skinCards') ?? [];
    final filtered = <String>[];
    for (final item in list) {
      final decoded = Map<String, dynamic>.from(
        await compute(_decodeJson, item),
      );
      if (decoded['id'] != cardId) filtered.add(item);
    }
    await prefs.setStringList('skinCards', filtered);
  }

  static Future<void> setActiveSkin(String skinId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('activeSkinId', skinId);
  }

  static Future<String?> getActiveSkin() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('activeSkinId');
  }

  static Future<String> getPlayerName() async {
    final prefs = await SharedPreferences.getInstance();
    final rawName = prefs.getString('playerName')?.trim() ?? '';
    return rawName.isEmpty ? defaultPlayerName : rawName;
  }

  static Future<void> setPlayerName(String name) async {
    final prefs = await SharedPreferences.getInstance();
    final safeName = name.trim();
    if (safeName.isEmpty) {
      await prefs.remove('playerName');
      return;
    }
    await prefs.setString('playerName', safeName);
  }

  static Future<String?> getProfileAvatarSkinId() async {
    final prefs = await SharedPreferences.getInstance();
    final skinId = prefs.getString('profileAvatarSkinId')?.trim();
    if (skinId == null || skinId.isEmpty) return null;
    return skinId;
  }

  static Future<void> setProfileAvatarSkinId(String? skinId) async {
    final prefs = await SharedPreferences.getInstance();
    final safeSkinId = skinId?.trim() ?? '';
    if (safeSkinId.isEmpty) {
      await prefs.remove('profileAvatarSkinId');
      return;
    }
    await prefs.setString('profileAvatarSkinId', safeSkinId);
  }

  // JSON encode/decode helpers
  static String _encodeJson(Map<String, dynamic> map) =>
      const JsonEncoder().convert(map);
  static Map<String, dynamic> _decodeJson(String json) =>
      const JsonDecoder().convert(json);
  // === GOLD MULTIPLIER ===
  static Future<double> getGoldMultiplier() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble('goldMultiplier') ?? 1.0;
  }

  static Future<void> saveGoldMultiplier(double multiplier) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('goldMultiplier', multiplier);
  }
  // === SETTİNGS ===

  static Future<bool> getSoundEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('soundEnabled') ?? true;
  }

  static Future<void> setSoundEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('soundEnabled', value);
  }
  // === SKOR SİSTEMİ ===

  static Future<int> getHighScore() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt('highScore') ?? 0;
  }

  static Future<void> saveHighScore(int score) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('highScore', score);
  }

  static Future<void> saveScoreToHistory(int score) async {
    final prefs = await SharedPreferences.getInstance();
    List<String> scoreList = prefs.getStringList('scoreHistory') ?? [];
    scoreList.add(score.toString());
    await prefs.setStringList('scoreHistory', scoreList);
  }

  // === REACH METER (MESAFE SİSTEMİ) ===

  static Future<double> getHighestReach() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble('highestReach') ?? 0.0;
  }

  static Future<void> saveHighestReach(double meters) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('highestReach', meters);
  }

  // === UZAY ALTINI (COIN) SİSTEMİ ===

  static Future<double> getSpaceCoins() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble('spaceCoins') ?? 0.0;
  }

  static Future<void> saveSpaceCoins(double coins) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('spaceCoins', coins);
  }

  // Generic getInt and setInt for modular upgrade persistence
  static Future<int?> getInt(String key) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(key);
  }

  static Future<void> setInt(String key, int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(key, value);
  }

  static String _podUpgradeKey(String podId, String type) =>
      'pod_upgrade_${podId}_$type';

  static Future<int?> getPodUpgradeLevel(String podId, String type) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_podUpgradeKey(podId, type));
  }

  static Future<void> setPodUpgradeLevel(
    String podId,
    String type,
    int level,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_podUpgradeKey(podId, type), level);
  }

  static Future<void> migrateLegacyUpgradesToPods(List<String> podIds) async {
    final prefs = await SharedPreferences.getInstance();
    final speedLevel = prefs.getInt('pod_speed_level') ?? 0;
    final goldLevel = prefs.getInt('gold_multiplier_level') ?? 0;
    final weaponLevel = prefs.getInt('weapon_level') ?? 0;
    final rocketLevel = prefs.getInt('rocket_level') ?? 0;

    for (final podId in podIds) {
      final speedKey = _podUpgradeKey(podId, 'speed');
      final goldKey = _podUpgradeKey(podId, 'gold');
      final weaponKey = _podUpgradeKey(podId, 'weapon');
      final rocketKey = _podUpgradeKey(podId, 'rocket');

      if (!prefs.containsKey(speedKey)) {
        await prefs.setInt(speedKey, speedLevel);
      }
      if (!prefs.containsKey(goldKey)) {
        await prefs.setInt(goldKey, goldLevel);
      }
      if (!prefs.containsKey(weaponKey)) {
        await prefs.setInt(weaponKey, weaponLevel);
      }
      if (!prefs.containsKey(rocketKey)) {
        await prefs.setInt(rocketKey, rocketLevel);
      }
    }
  }

  static Future<void> syncPodUpgradesToGameplay(String podId) async {
    final prefs = await SharedPreferences.getInstance();
    final speedLevel = prefs.getInt(_podUpgradeKey(podId, 'speed')) ?? 0;
    final goldLevel = prefs.getInt(_podUpgradeKey(podId, 'gold')) ?? 0;
    final weaponLevel = prefs.getInt(_podUpgradeKey(podId, 'weapon')) ?? 0;
    final rocketLevel = prefs.getInt(_podUpgradeKey(podId, 'rocket')) ?? 0;

    await prefs.setInt('pod_speed_level', speedLevel);
    await prefs.setInt('goalUpgradeLevel', speedLevel);
    await prefs.setDouble('currentGoalKm', 150.0 + (speedLevel * 10.0));

    await prefs.setInt('gold_multiplier_level', goldLevel);
    await prefs.setDouble('goldMultiplier', 1.0 + (goldLevel * 0.1));

    await prefs.setInt('weapon_level', weaponLevel);
    await prefs.setInt('rocket_level', rocketLevel);
  }

  static Future<void> addSpaceCoins(double amount) async {
    final current = await getSpaceCoins();
    await saveSpaceCoins(current + amount);
  }

  /// Tüm taş, mesafe ve yemek görevlerinin anahtarlarını günceller
  static Future<void> addAllQuestProgress({
    int stone = 0,
    int reach = 0,
    int food = 0,
    int level = 1,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    // Eski anahtar (korunuyor)
    final key = 'level_${level}_stones';
    final current = prefs.getInt(key) ?? 0;
    final claimedKey = 'level_${level}_quest_claimed';
    if (prefs.getBool(claimedKey) != true) {
      await prefs.setInt(key, current + stone);
    }

    // Taş görevleri (500'den 5000'e kadar)
    if (stone > 0) {
      for (int i = 1; i <= 10; i++) {
        final questKey = 'stone_${i}_collected';
        final currentQuestStones = prefs.getInt(questKey) ?? 0;
        await prefs.setInt(questKey, currentQuestStones + stone);
      }
    }

    // Mesafe görevleri (300'den 5000'e kadar, 100km aralıklarla)
    if (reach > 0) {
      final List<int> kmGoals = List.generate(48, (i) => 300 + i * 100);
      for (int i = 0; i < kmGoals.length; i++) {
        final questKeyReached = 'reach_${i + 1}_reached';
        await prefs.setInt(questKeyReached, reach);
      }
    }

    // Yemek görevleri (10'dan 100'e kadar, 10'ar 10'ar)
    if (food > 0) {
      for (int i = 1; i <= 10; i++) {
        final questKey = 'food_${i}_collected';
        final currentQuestFood = prefs.getInt(questKey) ?? 0;
        await prefs.setInt(questKey, currentQuestFood + food);
      }
    }
  }

  // === MESAFE HEDEFİ SİSTEMİ ===

  static Future<int> getGoalUpgradeLevel() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt('goalUpgradeLevel') ?? 0;
  }

  static Future<void> saveGoalUpgradeLevel(int level) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('goalUpgradeLevel', level);
  }

  static Future<double> getCurrentGoalKm() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble('currentGoalKm') ?? 150.0;
  }

  static Future<void> saveCurrentGoalKm(double km) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('currentGoalKm', km);
  }

  // === TUTORIAL ===

  static Future<bool> isFirstTime() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('firstTime') ?? true;
  }

  static Future<void> setFirstTimeComplete() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('firstTime', false);
  }

  static Future<bool> isTutorialCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('tutorialCompleted') ?? false;
  }

  static Future<void> setTutorialCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('tutorialCompleted', true);
  }

  // Per-level tutorial tracking: whether the tutorial for a given level
  // (e.g. showing dangerous rocks) has already been shown.
  static Future<bool> isLevelTutorialShown(int level) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('level_${level}_tutorial_shown') ?? false;
  }

  static Future<void> setLevelTutorialShown(int level) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('level_${level}_tutorial_shown', true);
  }

  // === AD-FREE / SUBSCRIPTION LIKE FLAG ===
  // Save a timestamp (millisecondsSinceEpoch) until which ads should be suppressed.
  static Future<void> saveAdFreeUntil(DateTime until) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('adFreeUntil', until.millisecondsSinceEpoch);
  }

  static Future<int?> getAdFreeUntilMillis() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt('adFreeUntil');
  }

  static Future<bool> isAdFreeActive() async {
    final prefs = await SharedPreferences.getInstance();
    final until = prefs.getInt('adFreeUntil') ?? 0;
    return DateTime.now().millisecondsSinceEpoch < until;
  }

  static Future<void> clearAdFree() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('adFreeUntil');
  }

  // === DAILY SHIELD ===
  // Store dates in 'yyyy-MM-dd' format for comparison
  static String _todayKeyString() =>
      DateTime.now().toIso8601String().split('T').first;

  static Future<String?> getLastShieldGrantedDate() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('shield_granted_date');
  }

  static Future<void> setShieldGrantedToday() async {
    final prefs = await SharedPreferences.getInstance();
    final today = _todayKeyString();
    await prefs.setString('shield_granted_date', today);
    // mark not consumed yet
    await prefs.setBool('shield_consumed_today', false);
  }

  static Future<bool> isShieldGrantedToday() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString('shield_granted_date');
    if (stored == null) return false;
    return stored == _todayKeyString();
  }

  static Future<bool> isShieldConsumedToday() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('shield_consumed_today') ?? false;
  }

  static Future<bool> isShieldAvailableToday() async {
    final granted = await isShieldGrantedToday();
    if (!granted) return false;
    final consumed = await isShieldConsumedToday();
    return !consumed;
  }

  static Future<void> consumeShieldToday() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('shield_consumed_today', true);
  }

  // === INTERSTITIAL PLAY COUNTER ===
  static Future<int> getGamesPlayedSinceLastAd() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt('gamesPlayedSinceLastAd') ?? 0;
  }

  static Future<void> saveGamesPlayedSinceLastAd(int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('gamesPlayedSinceLastAd', value);
  }

  // === INTERSTITIAL FREQUENCY (how many games between interstitials) ===
  static const int defaultInterstitialFrequency = 3;

  static Future<int> getGamesUntilNextAd() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt('gamesUntilNextAd') ?? defaultInterstitialFrequency;
  }

  static Future<void> saveGamesUntilNextAd(int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('gamesUntilNextAd', value);
  }

  // === PER-LEVEL QUESTS / TASKS ===
  // Default targets and rewards for 8 levels
  static const Map<int, int> _defaultQuestTargets = {
    1: 500,
    2: 750,
    3: 1000,
    4: 1250,
    5: 1500,
    6: 2000,
    7: 2500,
    8: 3000,
  };

  static const Map<int, double> _defaultQuestRewards = {
    1: 30000.0,
    2: 60000.0,
    3: 80000.0,
    4: 100000.0,
    5: 150000.0,
    6: 200000.0,
    7: 250000.0,
    8: 350000.0,
  };

  static Future<int> getLevelQuestTarget(int level) async {
    return _defaultQuestTargets[level] ?? 500;
  }

  static Future<double> getLevelQuestReward(int level) async {
    return _defaultQuestRewards[level] ?? 1000.0;
  }

  static Future<int> getLevelStonesCollected(int level) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt('level_${level}_stones') ?? 0;
  }

  static Future<void> addLevelStones(int level, int count) async {
    final prefs = await SharedPreferences.getInstance();
    final key = 'level_${level}_stones';
    final current = prefs.getInt(key) ?? 0;
    // Do not increase collected stones if the quest for this level is already claimed
    final claimedKey = 'level_${level}_quest_claimed';
    if (prefs.getBool(claimedKey) == true) return;
    await prefs.setInt(key, current + count);
  }

  static Future<bool> isLevelQuestClaimed(int level) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('level_${level}_quest_claimed') ?? false;
  }

  static Future<void> claimLevelQuest(int level) async {
    final prefs = await SharedPreferences.getInstance();
    final claimedKey = 'level_${level}_quest_claimed';
    if (prefs.getBool(claimedKey) == true) return;
    final reward = _defaultQuestRewards[level] ?? 1000.0;
    // Mark claimed first then give reward
    await prefs.setBool(claimedKey, true);
    final currentCoins = prefs.getDouble('spaceCoins') ?? 0.0;
    await prefs.setDouble('spaceCoins', currentCoins + reward);
  }

  // === GALAKTİK SEKTÖR SİSTEMİ ===

  /// Tüm oyun boyunca biriktirilen toplam km (kümülatif)
  static Future<double> getKumulatifMesafe() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble('kumulatifMesafe') ?? 0.0;
  }

  /// Bir run tamamlandığında kümülatif mesafeye ekle
  static Future<void> addKumulatifMesafe(double km) async {
    final prefs = await SharedPreferences.getInstance();
    final current = prefs.getDouble('kumulatifMesafe') ?? 0.0;
    await prefs.setDouble('kumulatifMesafe', current + km);
  }

  /// Tamamlanan sektörlerin indexlerini al (0-5)
  static Future<List<int>> getTamamlananSektorler() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList('tamamlananSektorler') ?? [];
    return list.map((e) => int.tryParse(e) ?? -1).where((e) => e >= 0).toList();
  }

  /// Bir sektörü tamamlandı olarak işaretle
  static Future<void> sektorTamamla(int sektorIndex) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList('tamamlananSektorler') ?? [];
    final key = sektorIndex.toString();
    if (!list.contains(key)) {
      list.add(key);
      await prefs.setStringList('tamamlananSektorler', list);
    }
  }

  /// Kümülatif mesafeye bakarak yeni tamamlanan sektörleri döner ve işaretler.
  /// Dönen liste yeni tamamlanan sektörlerin indexlerini içerir (ödül için).
  // === ONBOARDING TUTORIAL ===

  static Future<int> getGamesCompletedCount() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt('gamesCompletedCount') ?? 0;
  }

  static Future<void> incrementGamesCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    final current = prefs.getInt('gamesCompletedCount') ?? 0;
    await prefs.setInt('gamesCompletedCount', current + 1);
  }

  static Future<bool> isUpgradeOnboardingComplete() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('upgradeOnboardingComplete') ?? false;
  }

  static Future<void> completeUpgradeOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('upgradeOnboardingComplete', true);
  }

  // === GALAKTİK SEKTÖR checkAndAward ===

  static Future<List<int>> checkAndAwardSectors(
    List<double> sectorTargets,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final kumulatif = prefs.getDouble('kumulatifMesafe') ?? 0.0;
    final tamamlananList = prefs.getStringList('tamamlananSektorler') ?? [];
    final tamamlananSet = tamamlananList
        .map((e) => int.tryParse(e) ?? -1)
        .toSet();

    final yeniTamamlananlar = <int>[];
    for (int i = 0; i < sectorTargets.length; i++) {
      if (!tamamlananSet.contains(i) && kumulatif >= sectorTargets[i]) {
        yeniTamamlananlar.add(i);
        tamamlananList.add(i.toString());
        tamamlananSet.add(i);
      }
    }

    if (yeniTamamlananlar.isNotEmpty) {
      await prefs.setStringList('tamamlananSektorler', tamamlananList);
    }

    return yeniTamamlananlar;
  }

  // === WEAPON UPGRADE ===
  static Future<int> getWeaponLevel() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt('weapon_level') ?? 0;
  }

  static Future<void> setWeaponLevel(int level) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('weapon_level', level);
  }

  // === ROCKET LAUNCHER UPGRADE ===
  static Future<int> getRocketLevel() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt('rocket_level') ?? 0;
  }

  static Future<void> setRocketLevel(int level) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('rocket_level', level);
  }

  // === CHEST SİSTEMİ ===

  /// Günlük ücretsiz sandık alındı mı?
  static Future<bool> isDailyFreeChestClaimed() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString('daily_free_chest_date');
    if (stored == null) return false;
    return stored == _todayKeyString();
  }

  /// Günlük ücretsiz sandığı bugün alındı olarak işaretle
  static Future<void> claimDailyFreeChest() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('daily_free_chest_date', _todayKeyString());
  }

  /// Bugün reklam sandığı alındı mı?
  static Future<bool> isDailyAdChestClaimed() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString('daily_ad_chest_date');
    if (stored == null) return false;
    return stored == _todayKeyString();
  }

  /// Reklam sandığını bugün alındı olarak işaretle
  static Future<void> claimDailyAdChest() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('daily_ad_chest_date', _todayKeyString());
  }

  // === CAN SİSTEMİ (LIVES) ===
  static const int livesMax = 10;
  static const int livesRegenMinutes = 45;
  static const String _livesCountKey = 'lives_count';
  static const String _livesLastRegenKey = 'lives_last_regen_ms';

  /// Mevcut can sayısını ve son üretim zamanını alır,
  /// geçen süreye göre üretilen canları ekler ve kaydeder.
  static Future<int> getLivesWithRegen() async {
    final prefs = await SharedPreferences.getInstance();
    int current = prefs.getInt(_livesCountKey) ?? livesMax;
    final lastMs = prefs.getInt(_livesLastRegenKey) ??
        DateTime.now().millisecondsSinceEpoch;

    if (current >= livesMax) {
      // Dolu – sadece zamanı sıfırla
      await prefs.setInt(
          _livesLastRegenKey, DateTime.now().millisecondsSinceEpoch);
      await prefs.setInt(_livesCountKey, livesMax);
      return livesMax;
    }

    final now = DateTime.now().millisecondsSinceEpoch;
    final elapsed = now - lastMs;
    final regenMs = livesRegenMinutes * 60 * 1000;
    final regenerated = elapsed ~/ regenMs;

    if (regenerated > 0) {
      current = (current + regenerated).clamp(0, livesMax);
      final newLastMs = lastMs + regenerated * regenMs;
      await prefs.setInt(_livesCountKey, current);
      await prefs.setInt(_livesLastRegenKey, newLastMs);
    }

    return current;
  }

  /// Sadece mevcut can sayısını döner (üretim hesabı yapmaz, hızlı okuma).
  static Future<int> getLivesRaw() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_livesCountKey) ?? livesMax;
  }

  /// Sonraki can üretimine kalan milisaniyeyi döner.
  static Future<int> msUntilNextLife() async {
    final prefs = await SharedPreferences.getInstance();
    final current = prefs.getInt(_livesCountKey) ?? livesMax;
    if (current >= livesMax) return 0;
    final lastMs = prefs.getInt(_livesLastRegenKey) ??
        DateTime.now().millisecondsSinceEpoch;
    final regenMs = livesRegenMinutes * 60 * 1000;
    final elapsed = DateTime.now().millisecondsSinceEpoch - lastMs;
    final remaining = regenMs - (elapsed % regenMs);
    return remaining.clamp(0, regenMs);
  }

  /// Bir can harca (oyun başlarken çağrılır).
  static Future<int> consumeLife() async {
    final prefs = await SharedPreferences.getInstance();
    final current = await getLivesWithRegen();
    if (current <= 0) return 0;
    final newCount = current - 1;
    await prefs.setInt(_livesCountKey, newCount);
    // Eğer bu ilk harcamaysa üretim saatini başlat
    if (newCount < livesMax) {
      final lastMs = prefs.getInt(_livesLastRegenKey);
      if (lastMs == null) {
        await prefs.setInt(
            _livesLastRegenKey, DateTime.now().millisecondsSinceEpoch);
      }
    }
    return newCount;
  }

  /// Can ekle (reklam ödülü vb.).
  static Future<int> addLife(int amount) async {
    final prefs = await SharedPreferences.getInstance();
    final current = await getLivesWithRegen();
    final newCount = (current + amount).clamp(0, livesMax);
    await prefs.setInt(_livesCountKey, newCount);
    return newCount;
  }
}
