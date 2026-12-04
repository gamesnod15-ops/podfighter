import 'package:flutter/material.dart';

import '../../entities/enemies/enemy_type.dart';
import '../../game_systems/enemy_formation_system.dart';

/// Formasyon d��manlar�n� ve mermilerini [Positioned] widget listesi olarak �retir.
/// �retilen widgetlar do�rudan oyun ekran� Stack'ine spread edilir; i� i�e Stack gereksiz.
class EnemyFormationLayer {
  const EnemyFormationLayer._();

  /// Oyun ekran�n�n d�� Stack'ine eklenecek [Positioned] widget listesi.
  static List<Widget> buildChildren({
    required EnemyFormationSystem formation,
    required double screenWidth,
    required double screenHeight,
    bool drawEnemyBullets = true,
  }) {
    final fid = formation.formationId;
    final widgets = <Widget>[];

    for (int i = 0; i < formation.enemies.length; i++) {
      final enemy = formation.enemies[i];
      if (!enemy.isAlive) continue;
      widgets.add(
        Positioned(
          key: ValueKey('e_${fid}_$i'),
          left: enemy.x * screenWidth - enemy.size / 2,
          top: enemy.y * screenHeight - enemy.size / 2,
          width: enemy.size,
          height: enemy.size,
          child: Transform.rotate(
            angle: enemy.angle,
            child: Image.asset(enemy.assetPath, fit: BoxFit.contain),
          ),
        ),
      );
    }

    // �� High-tip mermiler ������������������������������������������������������
    if (drawEnemyBullets && formation.isHighType) {
      for (final b in formation.enemyBullets) {
        widgets.add(
          Positioned(
            key: ValueKey('eb_${fid}_${b.id}'),
            left: b.x * screenWidth - 5,
            top: b.y * screenHeight - 10,
            width: 10,
            height: 20,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: formation.enemyType == EnemyType.highBlue
                    ? const Color(0xFF44AAFF)
                    : const Color(0xFF88FF44),
                borderRadius: BorderRadius.circular(4),
                boxShadow: [
                  BoxShadow(
                    color:
                        (formation.enemyType == EnemyType.highBlue
                                ? const Color(0xFF44AAFF)
                                : const Color(0xFF88FF44))
                            .withValues(alpha: 0.7),
                    blurRadius: 6,
                    spreadRadius: 2,
                  ),
                ],
              ),
            ),
          ),
        );
      }
    }

    return widgets;
  }
}
