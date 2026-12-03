import 'package:shared_preferences/shared_preferences.dart';

/// Player data service for managing player profile information
class PlayerDataService {
  static const String _playerNameKey = 'playerName';
  static const String _profileAvatarSkinIdKey = 'profileAvatarSkinId';
  static const String _activeSkinKey = 'activeSkin';
  static const String _ownedSkinsKey = 'ownedSkins';
  static const String _defaultPlayerName = 'Uzay Pilotu';

  static Future<String> getPlayerName() async {
    final prefs = await SharedPreferences.getInstance();
    final rawName = prefs.getString(_playerNameKey)?.trim() ?? '';
    return rawName.isEmpty ? _defaultPlayerName : rawName;
  }

  static Future<void> setPlayerName(String name) async {
    final prefs = await SharedPreferences.getInstance();
    final safeName = name.trim();
    if (safeName.isEmpty) {
      await prefs.remove(_playerNameKey);
      return;
    }
    await prefs.setString(_playerNameKey, safeName);
  }

  static Future<String?> getProfileAvatarSkinId() async {
    final prefs = await SharedPreferences.getInstance();
    final skinId = prefs.getString(_profileAvatarSkinIdKey)?.trim();
    return skinId?.isEmpty == true ? null : skinId;
  }

  static Future<void> setProfileAvatarSkinId(String? skinId) async {
    final prefs = await SharedPreferences.getInstance();
    final safeSkinId = skinId?.trim() ?? '';
    if (safeSkinId.isEmpty) {
      await prefs.remove(_profileAvatarSkinIdKey);
      return;
    }
    await prefs.setString(_profileAvatarSkinIdKey, safeSkinId);
  }

  static Future<String?> getActiveSkin() async {
    final prefs = await SharedPreferences.getInstance();
    final skinId = prefs.getString(_activeSkinKey)?.trim();
    return skinId?.isEmpty == true ? null : skinId;
  }

  static Future<void> setActiveSkin(String? skinId) async {
    final prefs = await SharedPreferences.getInstance();
    final safeSkinId = skinId?.trim() ?? '';
    if (safeSkinId.isEmpty) {
      await prefs.remove(_activeSkinKey);
      return;
    }
    await prefs.setString(_activeSkinKey, safeSkinId);
  }

  static Future<List<String>> getOwnedPodSkins() async {
    final prefs = await SharedPreferences.getInstance();
    final skinsJson = prefs.getStringList(_ownedSkinsKey) ?? [];
    return skinsJson;
  }

  static Future<void> addOwnedPodSkin(String skinId) async {
    final prefs = await SharedPreferences.getInstance();
    final skins = prefs.getStringList(_ownedSkinsKey) ?? [];
    if (!skins.contains(skinId)) {
      skins.add(skinId);
      await prefs.setStringList(_ownedSkinsKey, skins);
    }
  }
}
