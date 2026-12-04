import 'dart:math' as math;

import '../entities/enemies/enemy_type.dart';
import '../entities/enemies/formation_enemy.dart';

/// Formasyon şekli
enum FormationShape { triangle, square, rectangle, diamond, pentagon, hexagon }

class EnemyFormationSystem {
  final EnemyType enemyType;
  final FormationShape shape;

  /// Widget key üretimi için benzersiz ID
  final int formationId;
  static int _formationIdCounter = 0;

  final List<FormationEnemy> enemies = [];

  double _formationY;
  final double rowSpacing;
  final double colSpacing;
  final double centerX;
  final double speed;

  bool _isHovering = false;
  double _hoverAngle = 0.0;
  List<double> _hoverBaseXs = [];
  static const double _hoverAmplitude = 0.025;
  static const double _hoverSpeed = 0.0015;

  bool get isActive => enemies.any((e) => e.isAlive);
  bool get isOffScreen => !_isHovering && _formationY > 1.15;
  bool get isHighType =>
      enemyType == EnemyType.highBlue || enemyType == EnemyType.highGrek;

  final List<({int id, double x, double y, double speed})> enemyBullets = [];
  int _bulletIdCounter = 0;
  double _fireTimer = 0.0;
  static const double _fireIntervalMs = 1200.0;

  /// Şekle göre satır sayıları (index 0 = öndeki satır, oyuncuya önce çarpar)
  static const Map<FormationShape, List<int>> _shapeRowCounts = {
    FormationShape.triangle: [1, 2, 3, 4, 5], // üçgen ucu önde
    FormationShape.square: [4, 4, 4, 4], // 4×4 kare
    FormationShape.rectangle: [5, 5, 5], // 5×3 dikdörtgen
    FormationShape.diamond: [1, 3, 5, 3, 1], // baklava (eşkenar dörtgen)
    FormationShape.pentagon: [2, 4, 5, 4, 2], // beşgen
    FormationShape.hexagon: [3, 4, 4, 3], // altıgen
  };

  EnemyFormationSystem({
    required this.enemyType,
    this.shape = FormationShape.triangle,
    this.centerX = 0.5,
    // Boşluk: düşman boyutu ~54px, 400px referans ekranında 0.165 → ~66px merkez araşı = 12px boşluk
    this.rowSpacing = 0.14,
    this.colSpacing = 0.165,
    double? speed,
  }) : formationId = _formationIdCounter++,
       _formationY = 0.0,
       speed = speed ?? enemyType.config.speed {
    final counts = _shapeRowCounts[shape]!;
    // Ön satır ekranın hemen üstüne konumlanır, arka satırlar daha yukarıda
    _formationY = -0.06 - (counts.length - 1) * rowSpacing;
    _spawnFormation();
  }

  void _spawnFormation() {
    enemies.clear();
    final counts = _shapeRowCounts[shape]!;

    for (int row = 0; row < counts.length; row++) {
      final int count = counts[row];
      final double rowY = _formationY + row * rowSpacing;

      for (int col = 0; col < count; col++) {
        final double rowWidth = (count - 1) * colSpacing;
        final double startX = centerX - rowWidth / 2.0;
        final double x = startX + col * colSpacing;

        enemies.add(
          FormationEnemy(type: enemyType, row: row, col: col, x: x, y: rowY),
        );
      }
    }
  }

  void update(double deltaTime) {
    if (!isActive) return;

    final double deltaTimeMs = deltaTime * 1000.0;

    if (isHighType) {
      // Hover mechanic: stop falling at a visible Y and oscillate horizontally
      if (!_isHovering && _formationY > 0.15) {
        _isHovering = true;
        _hoverBaseXs = enemies.map((e) => e.x).toList();
      }

      if (_isHovering) {
        _hoverAngle += _hoverSpeed;
        for (int i = 0; i < enemies.length; i++) {
          if (!enemies[i].isAlive) continue;
          enemies[i].x =
              _hoverBaseXs[i] +
              math.sin(_hoverAngle + i * 1.2) * _hoverAmplitude;
          enemies[i].update(deltaTimeMs);
        }
      } else {
        _formationY += speed * deltaTime;
        for (final enemy in enemies) {
          if (!enemy.isAlive) continue;
          enemy.y += speed * deltaTime;
          enemy.update(deltaTimeMs);
        }
      }

      _fireTimer += deltaTimeMs;
      if (_fireTimer >= _fireIntervalMs) {
        _fireTimer -= _fireIntervalMs;
        _fireEnemyBullets();
      }
      enemyBullets.removeWhere((b) => b.y > 1.1);
      for (int i = 0; i < enemyBullets.length; i++) {
        final b = enemyBullets[i];
        enemyBullets[i] = (id: b.id, x: b.x, y: b.y + b.speed, speed: b.speed);
      }
    } else {
      _formationY += speed * deltaTime;
      for (final enemy in enemies) {
        if (!enemy.isAlive) continue;
        enemy.y += speed * deltaTime;
        enemy.update(deltaTimeMs);
      }
    }
  }

  /// Which wing cannon fires next (enemies alternate left / right).
  bool _leftWing = false;

  /// Each enemy fires one fast green laser bolt from a wing cannon; the
  /// wings take turns from volley to volley.
  void _fireEnemyBullets() {
    _leftWing = !_leftWing;
    for (final e in enemies) {
      if (!e.isAlive || e.y < 0.0 || e.y > 1.1) continue;
      enemyBullets.add((
        id: _bulletIdCounter++,
        x: e.x + (_leftWing ? -0.03 : 0.03),
        y: e.y + 0.04,
        speed: 0.012,
      ));
    }
  }

  List<FormationEnemy> checkPodCollision({
    required double podCenterX,
    required double podCenterY,
    required double podNormalizedRadius,
  }) {
    final hits = <FormationEnemy>[];
    for (final enemy in enemies) {
      if (!enemy.isAlive) continue;
      final dx = enemy.x - podCenterX;
      final dy = enemy.y - podCenterY;
      final dist = math.sqrt(dx * dx + dy * dy);
      if (dist < podNormalizedRadius) hits.add(enemy);
    }
    return hits;
  }

  FormationEnemy? checkBulletCollision({
    required double bulletX,
    required double bulletY,
    required double screenWidth,
    int bulletDamage = 1,
  }) {
    for (final enemy in enemies) {
      if (!enemy.isAlive) continue;
      final halfSize = enemy.normalizedSize(screenWidth) / 2.0;
      if ((bulletX - enemy.x).abs() < halfSize &&
          (bulletY - enemy.y).abs() < halfSize) {
        enemy.takeDamage(bulletDamage);
        return enemy;
      }
    }
    return null;
  }

  /// Rastgele tip + rastgele şekil ile yeni formasyon
  static EnemyFormationSystem random() {
    final rng = math.Random();
    final type = EnemyType.values[rng.nextInt(EnemyType.values.length)];
    final shape =
        FormationShape.values[rng.nextInt(FormationShape.values.length)];
    return EnemyFormationSystem(enemyType: type, shape: shape);
  }

  /// Belirli tip, rastgele şekil
  static EnemyFormationSystem of(EnemyType type, {FormationShape? shape}) {
    final rng = math.Random();
    final s =
        shape ??
        FormationShape.values[rng.nextInt(FormationShape.values.length)];
    return EnemyFormationSystem(enemyType: type, shape: s);
  }
}

///
/// Üçgen düzeni (5 satır):
///   Satır 0:  ●                          → 1 düşman
///   Satır 1:  ● ●                        → 2 düşman
///   Satır 2:  ● ● ●                      → 3 düşman
///   Satır 3:  ● ● ● ●                    → 4 düşman
///   Satır 4:  ● ● ● ● ●                  → 5 düşman
///
/// Formasyon ekranın üstünden aşağı doğru hareket eder.
/// Tüm düşmanlar aynı anda güncellenir (grup hareketi).

