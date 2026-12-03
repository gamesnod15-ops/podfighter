import 'package:audioplayers/audioplayers.dart';

import 'game_settings.dart';

class AudioService {
  // Singleton pattern
  static final AudioService _instance = AudioService._internal();
  factory AudioService() => _instance;
  AudioService._internal() {
    GameSettings.instance.addListener(_onSettingsChanged);
  }

  double _lastMusicSetting = GameSettings.instance.musicVolume;

  /// Music follows the settings slider live; at 0 the track is paused and it
  /// resumes when the slider goes back up.
  void _onSettingsChanged() {
    final v = GameSettings.instance.musicVolume;
    if (v == _lastMusicSetting) return;
    final wasOff = _lastMusicSetting <= 0;
    _lastMusicSetting = v;
    _musicPlayer.setVolume(_musicVolume);
    if (v <= 0) {
      if (_isMusicPlaying) {
        _musicPlayer.pause();
        _isMusicPlaying = false;
      }
    } else if (wasOff && _currentMusic != null && soundEnabled) {
      final track = _currentMusic!;
      _currentMusic = null;
      playMusic(track);
    }
  }

  static double get _sfx => GameSettings.instance.sfxVolume;

  final AudioPlayer _audioPlayer = AudioPlayer();
  final AudioPlayer _buttonSoundPlayer = AudioPlayer();
  final AudioPlayer _musicPlayer = AudioPlayer();

  bool soundEnabled = true;
  String? _currentMusic;
  bool _isMusicPlaying = false;

  // Getter for current music
  String? get currentMusicValue => _currentMusic;

  // Ses seviyeleri: ayarlardaki kaydırıcılardan gelir
  double get _musicVolume => 0.7 * GameSettings.instance.musicVolume;
  double get _buttonVolume => 0.5 * _sfx;

  Future<void> playSound(String type) async {
    if (!soundEnabled || _sfx <= 0) return;

    switch (type) {
      case 'collect':
        try {
          await _audioPlayer.setVolume(0.7 * _sfx);
          await _audioPlayer.play(AssetSource('sounds/arcade-coin-sfx.wav'));
        } catch (_) {}
        break;
      case 'achievement':
        try {
          await _audioPlayer.setVolume(0.9 * _sfx);
          await _audioPlayer.play(AssetSource('sounds/arcade-coin-sfx.wav'));
        } catch (_) {}
        break;
      case 'tap':
        try {
          await _audioPlayer.setVolume(0.5 * _sfx);
          await _audioPlayer.play(AssetSource('sounds/arcade-coin-sfx.wav'));
        } catch (_) {}
        break;
      default:
        break;
    }
  }

  Future<void> playButtonSound() async {
    if (!soundEnabled || _sfx <= 0) return;
    await _buttonSoundPlayer.setVolume(_buttonVolume);
    await _buttonSoundPlayer.play(AssetSource('sounds/arcade-coin-sfx.wav'));
  }

  Future<void> playMusic(String musicType) async {
    // Eğer aynı müzik çalıyorsa ve duraklatılmamışsa, hiçbir şey yapma
    if (_currentMusic == musicType && _isMusicPlaying) {
      return;
    }

    String musicFile;
    switch (musicType) {
      case 'menu':
        musicFile = 'sounds/sound-game-menu.wav';
        break;
      default:
        return;
    }

    _currentMusic = musicType;
    await _musicPlayer.stop();
    await _musicPlayer.setReleaseMode(ReleaseMode.loop);
    await _musicPlayer.setVolume(_musicVolume);

    if (soundEnabled && GameSettings.instance.musicVolume > 0) {
      try {
        await _musicPlayer.play(AssetSource(musicFile));
        _isMusicPlaying = true;
      } catch (e) {
        _isMusicPlaying = false;
      }
    } else {
      _isMusicPlaying = false;
    }
  }

  Future<void> stopMusic() async {
    _isMusicPlaying = false;
    _currentMusic = null;
    await _musicPlayer.stop();
  }

  Future<void> pauseMusic() async {
    if (_isMusicPlaying) {
      await _musicPlayer.pause();
      _isMusicPlaying = false;
    }
  }

  Future<void> resumeMusic() async {
    if (_currentMusic != null &&
        !_isMusicPlaying &&
        GameSettings.instance.musicVolume > 0) {
      await _musicPlayer.resume();
      _isMusicPlaying = true;
    }
  }

  String? get currentMusic => _currentMusic;
  bool get isMusicPlaying => _isMusicPlaying;

  Future<void> setVolume(double volume) async {
    await _musicPlayer.setVolume(volume);
    await _buttonSoundPlayer.setVolume(volume);
    await _audioPlayer.setVolume(volume);
  }

  Future<void> toggleMute() async {
    if (soundEnabled) {
      // Ses açıksa kapat
      soundEnabled = false;
      await _musicPlayer.pause();
      _isMusicPlaying = false;
      await _musicPlayer.setVolume(0.0);
      await _buttonSoundPlayer.setVolume(0.0);
      await _audioPlayer.setVolume(0.0);
    } else {
      // Ses kapalıysa aç
      soundEnabled = true;
      await _musicPlayer.setVolume(_musicVolume);
      await _buttonSoundPlayer.setVolume(_buttonVolume);
      await _audioPlayer.setVolume(_buttonVolume);
      // Eğer bir müzik yüklüyse çalmaya başla
      if (_currentMusic != null) {
        await _musicPlayer.resume();
        _isMusicPlaying = true;
      } else {}
    }
  }

  void dispose() {
    _audioPlayer.dispose();
    _buttonSoundPlayer.dispose();
    _musicPlayer.dispose();
  }
}
