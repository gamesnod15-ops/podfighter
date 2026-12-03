import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:pod_fighter/services/data/storage/player_data_service.dart';
import 'package:pod_fighter/services/data/storage/progress_data_service.dart';
import 'package:pod_fighter/services/data/storage/currency_data_service.dart';
import 'package:pod_fighter/services/data/storage/preference_data_service.dart';
import 'package:pod_fighter/services/data/storage/upgrade_data_service.dart';

/// Player data provider
final playerNameProvider = FutureProvider<String>((ref) async {
  return await PlayerDataService.getPlayerName();
});

final profileAvatarProvider = FutureProvider<String?>((ref) async {
  return await PlayerDataService.getProfileAvatarSkinId();
});

/// Progress provider
final highestReachProvider = FutureProvider<double>((ref) async {
  return await ProgressDataService.getHighestReach();
});

final currentGoalProvider = FutureProvider<double>((ref) async {
  return await ProgressDataService.getCurrentGoalKm();
});

/// Currency provider
final spaceCoinsProvider = StateNotifierProvider<CoinNotifier, int>((ref) {
  return CoinNotifier();
});

class CoinNotifier extends StateNotifier<int> {
  CoinNotifier() : super(0) {
    _loadCoins();
  }

  Future<void> _loadCoins() async {
    final coins = await CurrencyDataService.getSpaceCoins();
    state = coins.toInt();
  }

  Future<void> addCoins(int amount) async {
    await CurrencyDataService.addSpaceCoins(amount.toDouble());
    final coins = await CurrencyDataService.getSpaceCoins();
    state = coins.toInt();
  }

  Future<void> removeCoins(int amount) async {
    await CurrencyDataService.removeSpaceCoins(amount.toDouble());
    final coins = await CurrencyDataService.getSpaceCoins();
    state = coins.toInt();
  }
}

/// Upgrade provider
final weaponLevelProvider = FutureProvider<int>((ref) async {
  return await UpgradeDataService.getWeaponLevel();
});

final rocketLevelProvider = FutureProvider<int>((ref) async {
  return await UpgradeDataService.getRocketLevel();
});

final speedLevelProvider = FutureProvider<int>((ref) async {
  return await UpgradeDataService.getSpeedLevel();
});

/// Preference provider
final soundEnabledProvider = StateNotifierProvider<SoundNotifier, bool>((ref) {
  return SoundNotifier();
});

class SoundNotifier extends StateNotifier<bool> {
  SoundNotifier() : super(true) {
    _loadSoundSetting();
  }

  Future<void> _loadSoundSetting() async {
    final enabled = await PreferenceDataService.isSoundEnabled();
    state = enabled;
  }

  Future<void> setSoundEnabled(bool enabled) async {
    await PreferenceDataService.setSoundEnabled(enabled);
    state = enabled;
  }
}
