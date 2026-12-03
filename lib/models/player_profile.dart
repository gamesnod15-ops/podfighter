import 'dart:math' as math;

import 'package:pod_fighter/models/skin_models.dart';
import 'package:pod_fighter/services/storage_service.dart';

class PlayerProfileSnapshot {
  final String displayName;
  final PodSkin avatarSkin;
  final double gold;
  final double cumulativeKm;
  final int totalExperience;
  final int level;
  final int levelExperience;
  final int experienceToNextLevel;
  final int completedSectorCount;
  final int ownedAvatarCount;
  final int upgradeLevel;

  const PlayerProfileSnapshot({
    required this.displayName,
    required this.avatarSkin,
    required this.gold,
    required this.cumulativeKm,
    required this.totalExperience,
    required this.level,
    required this.levelExperience,
    required this.experienceToNextLevel,
    required this.completedSectorCount,
    required this.ownedAvatarCount,
    required this.upgradeLevel,
  });

  String get avatarSkinId => avatarSkin.id;
  String get avatarAssetPath => avatarSkin.assetPath;
  String get avatarName => avatarSkin.name;
  bool get usesDefaultAvatar => avatarSkin.id == defaultPodSkinId;

  double get levelProgress {
    if (experienceToNextLevel <= 0) return 1.0;
    return (levelExperience / experienceToNextLevel).clamp(0.0, 1.0);
  }

  static Future<PlayerProfileSnapshot> load() async {
    final results = await Future.wait<dynamic>([
      StorageService.getPlayerName(),
      StorageService.getProfileAvatarSkinId(),
      StorageService.getActiveSkin(),
      StorageService.getOwnedPodSkins(),
      StorageService.getSpaceCoins(),
      StorageService.getKumulatifMesafe(),
      StorageService.getTamamlananSektorler(),
      StorageService.getInt('pod_speed_level'),
    ]);

    final displayName = results[0] as String;
    final savedAvatarId = results[1] as String?;
    final activeSkinId = results[2] as String?;
    final ownedSkinIds = List<String>.from(results[3] as List<String>);
    final gold = results[4] as double;
    final cumulativeKm = results[5] as double;
    final completedSectors = List<int>.from(results[6] as List<int>);
    final upgradeLevel = results[7] as int? ?? 0;

    final avatarSkin = _resolveAvatarSkin(
      savedAvatarId: savedAvatarId,
      activeSkinId: activeSkinId,
      ownedSkinIds: ownedSkinIds,
    );

    final totalExperience = _calculateExperience(
      cumulativeKm: cumulativeKm,
      completedSectorCount: completedSectors.length,
      ownedAvatarCount: ownedSkinIds.length,
      upgradeLevel: upgradeLevel,
    );
    final progression = PlayerProgression.fromExperience(totalExperience);

    return PlayerProfileSnapshot(
      displayName: displayName,
      avatarSkin: avatarSkin,
      gold: gold,
      cumulativeKm: cumulativeKm,
      totalExperience: totalExperience,
      level: progression.level,
      levelExperience: progression.levelExperience,
      experienceToNextLevel: progression.experienceToNextLevel,
      completedSectorCount: completedSectors.length,
      ownedAvatarCount: ownedSkinIds.length,
      upgradeLevel: upgradeLevel,
    );
  }

  static PodSkin _resolveAvatarSkin({
    required String? savedAvatarId,
    required String? activeSkinId,
    required List<String> ownedSkinIds,
  }) {
    final availableAvatarIds = <String>{defaultPodSkinId, ...ownedSkinIds};

    if (savedAvatarId != null && availableAvatarIds.contains(savedAvatarId)) {
      if (savedAvatarId == defaultPodSkinId) {
        return PodSkin(
          id: defaultPodSkinId,
          name: defaultPodSkinName,
          assetPath: defaultAvatarAssetPath,
        );
      }
      return podSkinById(savedAvatarId);
    }

    if (activeSkinId != null &&
        activeSkinId.isNotEmpty &&
        availableAvatarIds.contains(activeSkinId)) {
      if (activeSkinId == defaultPodSkinId) {
        return PodSkin(
          id: defaultPodSkinId,
          name: defaultPodSkinName,
          assetPath: defaultAvatarAssetPath,
        );
      }
      return podSkinById(activeSkinId);
    }

    return PodSkin(
      id: defaultPodSkinId,
      name: defaultPodSkinName,
      assetPath: defaultAvatarAssetPath,
    );
  }

  static int _calculateExperience({
    required double cumulativeKm,
    required int completedSectorCount,
    required int ownedAvatarCount,
    required int upgradeLevel,
  }) {
    final kmExperience = cumulativeKm.floor();
    final sectorExperience = completedSectorCount * 420;
    final avatarExperience = ownedAvatarCount * 60;
    final upgradeExperience = upgradeLevel * 45;

    return math.max(
      0,
      kmExperience + sectorExperience + avatarExperience + upgradeExperience,
    );
  }
}

class PlayerProgression {
  final int totalExperience;
  final int level;
  final int levelExperience;
  final int experienceToNextLevel;

  const PlayerProgression({
    required this.totalExperience,
    required this.level,
    required this.levelExperience,
    required this.experienceToNextLevel,
  });

  static PlayerProgression fromExperience(int totalExperience) {
    final normalizedExperience = math.max(0, totalExperience);
    var remainingExperience = normalizedExperience;
    var level = 1;
    var nextLevelRequirement = _experienceCostForLevel(level);

    while (remainingExperience >= nextLevelRequirement && level < 999) {
      remainingExperience -= nextLevelRequirement;
      level++;
      nextLevelRequirement = _experienceCostForLevel(level);
    }

    return PlayerProgression(
      totalExperience: normalizedExperience,
      level: level,
      levelExperience: remainingExperience,
      experienceToNextLevel: nextLevelRequirement,
    );
  }

  static int _experienceCostForLevel(int level) {
    final safeLevel = math.max(1, level);
    final linear = 180 + ((safeLevel - 1) * 70);
    final curve = math.pow(safeLevel, 1.35).round() * 8;
    return linear + curve;
  }
}
