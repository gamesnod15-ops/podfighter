/// 8 farklı düşman tipini tanımlar.
/// Her tip; iki idle frame, HP, hız ve görsel boyut bilgisi taşır.
enum EnemyType {
  black,
  gray,
  grek,
  highBlue,
  highGrek,
  pantGray,
  purp,
  red;

  String get slug {
    switch (this) {
      case EnemyType.black:
        return 'black';
      case EnemyType.gray:
        return 'gray';
      case EnemyType.grek:
        return 'grek';
      case EnemyType.highBlue:
        return 'high-blue';
      case EnemyType.highGrek:
        return 'high-grek';
      case EnemyType.pantGray:
        return 'pant-gray';
      case EnemyType.purp:
        return 'purp';
      case EnemyType.red:
        return 'red';
    }
  }

  String frame(int index) =>
      'assets/images/level-assets/enemies/enemy-$slug-${index + 1}.png';

  EnemyConfig get config {
    switch (this) {
      case EnemyType.black:
        return const EnemyConfig(
          hp: 1,
          speed: 0.06,
          size: 54,
          frameDurationMs: 500,
        );
      case EnemyType.gray:
        return const EnemyConfig(
          hp: 1,
          speed: 0.07,
          size: 54,
          frameDurationMs: 500,
        );
      case EnemyType.grek:
        return const EnemyConfig(
          hp: 2,
          speed: 0.05,
          size: 56,
          frameDurationMs: 450,
        );
      case EnemyType.highBlue:
        return const EnemyConfig(
          hp: 3,
          speed: 0.04,
          size: 60,
          frameDurationMs: 400,
        );
      case EnemyType.highGrek:
        return const EnemyConfig(
          hp: 3,
          speed: 0.04,
          size: 60,
          frameDurationMs: 400,
        );
      case EnemyType.pantGray:
        return const EnemyConfig(
          hp: 2,
          speed: 0.055,
          size: 56,
          frameDurationMs: 480,
        );
      case EnemyType.purp:
        return const EnemyConfig(
          hp: 2,
          speed: 0.06,
          size: 54,
          frameDurationMs: 460,
        );
      case EnemyType.red:
        return const EnemyConfig(
          hp: 1,
          speed: 0.08,
          size: 52,
          frameDurationMs: 380,
        );
    }
  }
}

/// Statik yapılandırma – her EnemyType için bir kez tanımlanır.
class EnemyConfig {
  /// Başlangıç can puanı
  final int hp;

  /// Piksel/saniye cinsinden aşağı hareket hızı (normalize)
  final double speed;

  /// Sprite genişlik/yüksekliği (piksel)
  final double size;

  /// İki frame arasındaki geçiş süresi (ms)
  final int frameDurationMs;

  const EnemyConfig({
    required this.hp,
    required this.speed,
    required this.size,
    required this.frameDurationMs,
  });
}
