import 'package:audioplayers/audioplayers.dart';

class AudioService {
  // Singleton pattern
  static final AudioService _instance = AudioService._internal();
  factory AudioService() => _instance;
  AudioService._internal();

  final AudioPlayer _audioPlayer = AudioPlayer();
  final AudioPlayer _buttonSoundPlayer = AudioPlayer();
  final AudioPlayer _musicPlayer = AudioPlayer();

  bool soundEnabled = true;
  String? _currentMusic;
  bool _isMusicPlaying = false;

  // Getter for current music
  String? get currentMusicValue => _currentMusic;

  // Ses seviyeleri
  final double _musicVolume = 0.5; // %50
  final double _buttonVolume = 0.5; // %50

  Future<void> playSound(String type) async {
    if (!soundEnabled) return;

    switch (type) {
      case 'collect':
        try {
          await _audioPlayer.setVolume(0.7);
          await _audioPlayer.play(AssetSource('sounds/arcade-coin-sfx.wav'));
        } catch (_) {}
        break;
      case 'achievement':
        try {
          await _audioPlayer.setVolume(0.9);
          await _audioPlayer.play(AssetSource('sounds/arcade-coin-sfx.wav'));
        } catch (_) {}
        break;
      case 'tap':
        try {
          await _audioPlayer.setVolume(0.5);
          await _audioPlayer.play(AssetSource('sounds/arcade-coin-sfx.wav'));
        } catch (_) {}
        break;
      default:
        break;
    }
  }

  Future<void> playButtonSound() async {
    if (!soundEnabled) return;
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

    if (soundEnabled) {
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
    if (_currentMusic != null && !_isMusicPlaying) {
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
