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

  final double speed;

  /// Per-enemy flight state (same order as [enemies]).
  final List<_Flight> _flights = [];
  final math.Random _rng = math.Random();

  /// Screen height / width, so sideways speeds look like vertical ones.
  static const double _aspect = 2.2;

  bool get isActive => enemies.any((e) => e.isAlive);

  /// True once every surviving ship has flown out of the screen.
  bool get isOffScreen {
    for (int i = 0; i < enemies.length; i++) {
      final e = enemies[i];
      if (!e.isAlive) continue;
      final f = _flights[i];
      if (f.phase != _Phase.leaving) return false;
      if (e.y < 1.15 && e.x > -0.2 && e.x < 1.2) return false;
    }
    return true;
  }

  bool get isHighType =>
      enemyType == EnemyType.highBlue || enemyType == EnemyType.highGrek;

  final List<({int id, double x, double y, double speed})> enemyBullets = [];
  int _bulletIdCounter = 0;
  double _fireTimer = 0.0;
  static const double _fireIntervalMs = 1200.0;

  /// Şekle göre satır sayıları — now only decides how many ships come.
  static const Map<FormationShape, List<int>> _shapeRowCounts = {
    FormationShape.triangle: [1, 2, 3, 4, 5],
    FormationShape.square: [4, 4, 4, 4],
    FormationShape.rectangle: [5, 5, 5],
    FormationShape.diamond: [1, 3, 5, 3, 1],
    FormationShape.pentagon: [2, 4, 5, 4, 2],
    FormationShape.hexagon: [3, 4, 4, 3],
  };

  EnemyFormationSystem({
    required this.enemyType,
    this.shape = FormationShape.triangle,
    double? speed,
  }) : formationId = _formationIdCounter++,
       speed = speed ?? enemyType.config.speed {
    _spawnFormation();
  }

  /// Ships no longer arrive as one block: each one enters on its own from
  /// the top or an upper side, after a small random delay, and races in a
  /// weaving, curving line toward the middle of the screen.
  void _spawnFormation() {
    enemies.clear();
    _flights.clear();
    final total = _shapeRowCounts[shape]!.fold<int>(0, (a, b) => a + b);
    final count = math.min(total, 6 + _rng.nextInt(4));
    double delay = 0;
    for (int i = 0; i < count; i++) {
      double x, y;
      final side = _rng.nextDouble();
      if (side < 0.5) {
        x = 0.1 + _rng.nextDouble() * 0.8;
        y = -0.08;
      } else if (side < 0.75) {
        x = -0.12;
        y = 0.02 + _rng.nextDouble() * 0.25;
      } else {
        x = 1.12;
        y = 0.02 + _rng.nextDouble() * 0.25;
      }
      enemies.add(
        FormationEnemy(type: enemyType, row: i, col: 0, x: x, y: y),
      );
      final f = _Flight(
        delay: delay,
        maxSpeed: 0.45 + _rng.nextDouble() * 0.5, // screen heights / s
        weaveAmp: 0.25 + _rng.nextDouble() * 0.55,
        weaveFreq: 2.0 + _rng.nextDouble() * 3.0,
        weavePhase: _rng.nextDouble() * math.pi * 2,
        roamTime: 5.0 + _rng.nextDouble() * 4.0,
      );
      _pickMiddleTarget(f);
      _flights.add(f);
      delay += 0.12 + _rng.nextDouble() * 0.35;
    }
  }

  void _pickMiddleTarget(_Flight f) {
    f.tx = 0.15 + _rng.nextDouble() * 0.7;
    f.ty = 0.2 + _rng.nextDouble() * 0.35;
  }

  void update(double deltaTime) {
    if (!isActive) return;
    final double deltaTimeMs = deltaTime * 1000.0;

    for (int i = 0; i < enemies.length; i++) {
      final e = enemies[i];
      if (!e.isAlive) continue;
      final f = _flights[i];
      f.t += deltaTime;
      e.update(deltaTimeMs);
      if (f.t < f.delay) continue;
      final age = f.t - f.delay;

      // Roamed long enough: dive out past the player, diagonally.
      if (f.phase != _Phase.leaving && age > f.roamTime) {
        f.phase = _Phase.leaving;
        f.tx = e.x + (_rng.nextDouble() - 0.5) * 0.9;
        f.ty = 1.4;
        f.maxSpeed *= 1.25;
      }

      // Direction to the target, in "square" units.
      final dx = (f.tx - e.x) * _aspect;
      final dy = f.ty - e.y;
      final dist = math.sqrt(dx * dx + dy * dy);
      if (f.phase == _Phase.diving && dist < 0.06) {
        f.phase = _Phase.roaming;
      }
      if (f.phase == _Phase.roaming && dist < 0.06) {
        _pickMiddleTarget(f);
      }
      double ux = 0, uy = 1;
      if (dist > 1e-4) {
        ux = dx / dist;
        uy = dy / dist;
      }
      // Weave side to side across the travel direction, so ships curve
      // instead of flying in straight lines.
      final w = math.sin(age * f.weaveFreq + f.weavePhase) * f.weaveAmp;
      final dirX = ux + -uy * w;
      final dirY = uy + ux * w;
      final dl = math.sqrt(dirX * dirX + dirY * dirY);
      // Slow down near a roaming target, full speed otherwise.
      final sp = f.maxSpeed *
          (f.phase == _Phase.roaming ? (0.35 + math.min(dist, 0.5)) : 1.0);
      final wantX = dirX / dl * sp;
      final wantY = dirY / dl * sp;
      final k = math.min(1.0, deltaTime * 4.0);
      f.vx += (wantX - f.vx) * k;
      f.vy += (wantY - f.vy) * k;
      e.x += f.vx * deltaTime / _aspect;
      e.y += f.vy * deltaTime;
      // Bank toward the direction of travel (sprites face down).
      e.angle = (-math.atan2(f.vx, f.vy.abs() + 0.15)).clamp(-0.7, 0.7);
    }

    if (isHighType) {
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
        speed: 0.0062, // slow enough to dodge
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


enum _Phase { diving, roaming, leaving }

class _Flight {
  final double delay;
  double maxSpeed;
  final double weaveAmp;
  final double weaveFreq;
  final double weavePhase;
  final double roamTime;
  _Phase phase = _Phase.diving;
  double t = 0;
  double vx = 0;
  double vy = 0;
  double tx = 0.5;
  double ty = 0.4;
  _Flight({
    required this.delay,
    required this.maxSpeed,
    required this.weaveAmp,
    required this.weaveFreq,
    required this.weavePhase,
    required this.roamTime,
  });
}
