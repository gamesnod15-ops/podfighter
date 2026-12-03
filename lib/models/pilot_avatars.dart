import 'skin_models.dart';

/// Astronaut avatars shown for each pod skin in the profile screens.
///
/// There are five astronaut suits; each pod skin maps to the suit whose
/// colour fits it best.
class PilotAvatars {
  PilotAvatars._();

  static const _dir = 'assets/images/avatars/';
  static const standart = '${_dir}helmet_standart.png';
  static const purple = '${_dir}helmet_purple.png';
  static const yellow = '${_dir}helmet_yellow.png';
  static const elemental = '${_dir}helmet_elemental.png';
  static const ice = '${_dir}helmet_ice.png';

  /// Large full-body portrait, available for the yellow suit.
  static const yellowPortrait = '${_dir}astronaut_yellow.png';

  static String helmetFor(String skinId) {
    if (skinId == defaultPodSkinId) return standart;
    final id = skinId.toLowerCase();
    bool has(List<String> keys) => keys.any(id.contains);
    if (has(['yellow', 'orange', 'gold', 'prime', 'retro'])) return yellow;
    if (has(['ice', 'blue', 'cyber', 'p1', 'p2', 'p3'])) return ice;
    if (has(['purple', 'dark', 'alien', 'alies', 'void'])) return purple;
    if (has(['element', 'red', 'predator', 'commander', 'fire'])) {
      return elemental;
    }
    return standart;
  }

  /// Portrait for the big profile circle.
  static String portraitFor(String skinId) {
    final h = helmetFor(skinId);
    return h == yellow ? yellowPortrait : h;
  }
}
