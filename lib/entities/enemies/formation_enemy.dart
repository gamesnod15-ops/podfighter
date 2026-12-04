import 'enemy_type.dart';

/// Formasyondaki her bir düşmanı temsil eden veri modeli.
/// Konum normalize edilmiş (0.0–1.0) ekran koordinatıdır.
class FormationEnemy {
  final EnemyType type;
  final EnemyConfig config;

  /// Formasyondaki satır ve sütun indeksi (debug / etiket için)
  final int row;
  final int col;

  /// Normalize ekran pozisyonu
  double x;
  double y;

  /// Bank angle while flying (radians, 0 = facing straight down).
  double angle = 0;

  /// Mevcut can puanı
  int hp;

  /// İki frame idle animasyonu: 0 veya 1
  int currentFrame = 0;

  /// Son frame değişiminden bu yana geçen süre (ms)
  double _frameTimer = 0.0;

  /// Düşman hayatta mı?
  bool isAlive = true;

  FormationEnemy({
    required this.type,
    required this.row,
    required this.col,
    required this.x,
    required this.y,
  }) : config = type.config,
       hp = type.config.hp;

  /// Sprite asset yolu – geçerli frame'e göre
  String get assetPath => type.frame(currentFrame);

  /// Görsel boyut (piksel)
  double get size => config.size;

  /// deltaTime: milisaniye cinsinden geçen süre
  void update(double deltaTimeMs) {
    if (!isAlive) return;

    // Idle animasyonu: zamanı biriktir, eşiği aşınca frame'i değiştir
    _frameTimer += deltaTimeMs;
    if (_frameTimer >= config.frameDurationMs) {
      _frameTimer -= config.frameDurationMs;
      currentFrame = 1 - currentFrame; // 0 ↔ 1 toggle
    }
  }

  /// Hasar al
  void takeDamage(int damage) {
    hp = (hp - damage).clamp(0, config.hp);
    if (hp == 0) isAlive = false;
  }

  /// Normalize çarpışma alanı (x, y merkezden)
  /// size / screenWidth → normalize width tahmini
  double normalizedSize(double screenWidth) => size / screenWidth;
}
