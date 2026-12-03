part of 'game_screen.dart';

extension _GameScreenGameLoopExt on _GameScreenState {
  Future<void> _updateFallingObjects() async {
    if (!mounted) return;

    // Boss güncellemelerini her frame çağır
    _updateBoss();

    // Boss savaşı sırasında (entering/fighting/dying) normal obje döngüsünü atla
    // ama silah sistemi hâlâ çalışmalı
    final bool bossActive =
        _bossPhase == BossPhase.entering ||
        _bossPhase == BossPhase.fighting ||
        _bossPhase == BossPhase.dying;

    final random = Random();
    bool endNow = false;
    // Ekran genişliğini bir kez al — collision hesabı için gerekli
    final screenW = MediaQuery.of(context).size.width;
    // Her frame veya km artışında eventleri kontrol et
    if (!bossActive) {
      for (var object in _fallingObjects) {
        // Apply per-object fall speed (allows graceful slowdown at level end)
        object.yPosition += object.fallSpeed * _cards.timeSlowFactor;
        object.rotation += object.rotationSpeed;
        if (_isEnding) {
          // Decelerate each object until it stops
          object.fallSpeed = (object.fallSpeed - 0.0005).clamp(0.0, 1.0);
        }
        // Determine flags and path early
        final path = object.assetPath;
        // These three are dangerous: hitting them should end the game
        final isDanger =
            path.endsWith('gray-rock.png') ||
            path.endsWith('rock.png') ||
            path.contains('spacestationdamaged') ||
            path.contains('stationdamaged');

        // --- COLLISION (merkez-merkezli, gerçek piksel genişliği) ---
        // Pod: left = screenW * _podPositionX - 20, width = 64 → görsel gövde ~40px
        // Nesne: görsel genişlikler: fuel 45, diamond 44, rock 50, station 90
        final double objW =
            path.contains('spacestationdamaged') || path.contains('station')
            ? 90.0
            : path == 'fuel_tank'
            ? 45.0
            : path.endsWith('rock.png') || path.endsWith('gray-rock.png')
            ? 50.0
            : 44.0;
        final double objCenterX = object.xPosition + (objW / 2.0) / screenW;
        final double podCenterX = _podPositionX + 12.0 / screenW;
        final double xThreshold =
            ((objW / 2.0) + 20.0) /
            screenW; // yarı genişlikler toplamı (pod gövdesi ~40px → yarısı 20)

        if (object.yPosition > 0.78 &&
            (objCenterX - podCenterX).abs() < xThreshold) {
          if (isDanger) {
            // Kalkan varsa tüket ve nesneyi sıfırla (oyunu bitirme)
            if (_shieldController != null && _shieldController!.consume()) {
              // Kalkanı storage'da da tüketülmüş olarak işaretle
              LivesDataService.consumeShieldToday();
              if (_cards.levelOf(CardId.shieldRegen) >= 5) {
                _shieldController!.grant();
              }
              object.yPosition = -0.2;
              object.xPosition = _safeRandomX(random);
              object.rotationSpeed =
                  (0.01 + random.nextDouble() * 0.04) *
                  (random.nextBool() ? 1 : -1);
              try {
                final media = MediaQuery.of(context).size;
                final fx = media.width * object.xPosition;
                final fy = media.height * object.yPosition;
                spawnShatterOverlay(
                  context,
                  position: Offset(fx, fy),
                  count: 20,
                );
              } catch (_) {}
              _vfx.explosion(_podNozzle().translate(0, -30), scale: 0.9,
                  tint: const Color(0xFF7FD4FF));
              _triggerPodHitFlash();
              _shakeScreen(4.0);
              continue;
            }
            // Kalkan yoksa oyunu bitir
            _explodeObject(object, scale: 1.6);
            _shakeScreen(10.0);
            try {
              final media = MediaQuery.of(context).size;
              final fx = media.width * object.xPosition;
              final fy = media.height * object.yPosition;
              try {
                spawnShatterOverlay(
                  context,
                  position: Offset(fx, fy),
                  count: 20,
                );
              } catch (_) {}
            } catch (_) {}
            AudioService().playSound('fail');
            endNow = true;
            // Freeze the reach meter immediately
            try {
              _reachTicker?.stop();
            } catch (_) {}
            _currentReachDouble = _currentReach.toDouble();
            _reachSpeedPerSec = 0.0;
            break; // stop processing further objects this tick
          }

          // Normal collectible: record stone and award reward
          // Nesneyi HEMEN sıfırla — await'ten önce yapılmalı.
          // Böylece async beklerken aynı nesne birden fazla frame'de
          // yeniden işlenip (reentrancy) fazladan coin vermez.
          object.yPosition = -0.2;
          object.xPosition = _safeRandomX(random);
          object.rotationSpeed =
              (0.01 + random.nextDouble() * 0.04) *
              (random.nextBool() ? 1 : -1);
          final assetsReset1 = _dangerRocksRemoved
              ? [
                  'assets/images/level-assets/accent-blue-diamond.png',
                  'assets/images/level-assets/accent-red-diamond.png',
                  'assets/images/level-assets/blue-diamond.png',
                  'assets/images/level-assets/orange-diamond.png',
                  'assets/images/level-assets/red-diamond.png',
                ]
              : [
                  'assets/images/level-assets/accent-blue-diamond.png',
                  'assets/images/level-assets/accent-red-diamond.png',
                  'assets/images/level-assets/blue-diamond.png',
                  'assets/images/level-assets/gray-rock.png',
                  'assets/images/level-assets/orange-diamond.png',
                  'assets/images/level-assets/red-diamond.png',
                  'assets/images/level-assets/rock.png',
                ];
          object.assetPath = assetsReset1[random.nextInt(assetsReset1.length)];

          // Yakıt bidonu toplandı: fuel artır, normal ödül döngüsünü atla
          if (path == 'fuel_tank') {
            _setState_(() {
              _fuelPercent = (_fuelPercent + 0.30).clamp(0.0, 1.0);
            });
            if (mounted) {
              final media = MediaQuery.of(context).size;
              _showFloatingText(
                media.width * object.xPosition,
                media.height * (object.yPosition + 0.05),
                '+Fuel',
              );
            }
            AudioService().playSound('collect');
            _taskRefresh++;
            continue;
          }

          // Ödülü hesapla ve hemen uygula — await'ten önce
          int reward = 5;
          if (path.contains('box')) {
            reward = 150;
          } else if (path.contains('station')) {
            reward = 100;
          } else if (path.contains('red')) {
            reward = 15;
          } else if (path.contains('blue')) {
            reward = 12;
          } else if (path.contains('orange')) {
            reward = 10;
          } else if (path.contains('accent')) {
            reward = 12;
          } else if (path.contains('gray') || path.endsWith('rock.png')) {
            reward = 0;
          }

          // Coin multiplier from DoubleEarnings card
          final int finalReward = (reward * _cards.coinMultiplier).round();
          _coins += finalReward;
          _taskRefresh++;

          // Rock collision: show shatter debris effect
          if (path.contains('gray') || path.endsWith('rock.png')) {
            try {
              final media = MediaQuery.of(context).size;
              final src = Offset(
                media.width * object.xPosition,
                media.height * object.yPosition,
              );
              spawnShatterOverlay(context, position: src, count: 18);
            } catch (_) {}
          }

          // Ses hemen çal — herhangi bir await'ten önce
          AudioService().playSound('collect');

          // Görev ilerlemesi: fire-and-forget (arka planda persist et)
          final isFood =
              path.endsWith('hamburger.png') || path.endsWith('cake.png');
          if (isFood) {
            StorageService.addAllQuestProgress(food: 1);
          } else {
            StorageService.addAllQuestProgress(stone: 1);
          }
        }

        if (object.yPosition > 1.0) {
          // Spawn block aktifken nesneleri yukarıda tut (energyWave ULTRA)
          if (_cards.isSpawnBlocked) {
            object.yPosition = -0.5;
            continue;
          }
          object.yPosition = -0.1;
          object.rotationSpeed =
              (0.01 + random.nextDouble() * 0.04) *
              (random.nextBool() ? 1 : -1);
          final int currentFuelTankCount = _fallingObjects
              .where((o) => o.assetPath == 'fuel_tank')
              .length;
          double fuelTankChance;
          if (_currentReach >= 300) {
            // 300km+ sonrası fuel box nadir düşer
            if (_fuelPercent > 0.6) {
              fuelTankChance = 0.02;
            } else if (_fuelPercent > 0.4) {
              fuelTankChance = 0.06;
            } else if (_fuelPercent > 0.2) {
              fuelTankChance = 0.12;
            } else {
              fuelTankChance = 0.25;
            }
          } else if (_fuelPercent > 0.6) {
            fuelTankChance = 0.08; // Fuel dolu: %8
          } else if (_fuelPercent > 0.4) {
            fuelTankChance = 0.18; // Orta: %18
          } else if (_fuelPercent > 0.2) {
            fuelTankChance = 0.35; // Düşük: %35
          } else {
            fuelTankChance = 0.55; // Kritik: %55
          }

          if (!_isEnding &&
              currentFuelTankCount == 0 &&
              random.nextDouble() < fuelTankChance) {
            object.assetPath = 'fuel_tank';
            object.xPosition = _safeRandomX(random);
            object.hitPoints = 1;
            object.maxHitPoints = 1;
          } else {
            final assetsReset2 = _dangerRocksRemoved
                ? [
                    'assets/images/level-assets/accent-blue-diamond.png',
                    'assets/images/level-assets/accent-red-diamond.png',
                    'assets/images/level-assets/blue-diamond.png',
                    'assets/images/level-assets/box.png',
                    'assets/images/level-assets/orange-diamond.png',
                    'assets/images/level-assets/red-diamond.png',
                  ]
                : [
                    'assets/images/level-assets/accent-blue-diamond.png',
                    'assets/images/level-assets/accent-red-diamond.png',
                    'assets/images/level-assets/blue-diamond.png',
                    'assets/images/level-assets/box.png',
                    'assets/images/level-assets/gray-rock.png',
                    'assets/images/level-assets/orange-diamond.png',
                    'assets/images/level-assets/red-diamond.png',
                    'assets/images/level-assets/rock.png',
                    'assets/images/level-assets/spacestationdamaged.png',
                  ];
            // Luck Field: değerli item spawn şansını artır
            List<String> spawnPool = List.from(assetsReset2);
            if (_cards.rareLuckBonus > 0) {
              final extraCount = (spawnPool.length * _cards.rareLuckBonus)
                  .ceil();
              const valuables = [
                'assets/images/level-assets/accent-blue-diamond.png',
                'assets/images/level-assets/accent-red-diamond.png',
                'assets/images/level-assets/blue-diamond.png',
              ];
              for (int e = 0; e < extraCount; e++) {
                spawnPool.add(valuables[e % valuables.length]);
              }
            }
            final newAsset = spawnPool[random.nextInt(spawnPool.length)];
            object.assetPath = newAsset;
            object.xPosition = _safeRandomX(random);
            final bool resetIsRock =
                newAsset.endsWith('gray-rock.png') ||
                newAsset.endsWith('rock.png') ||
                newAsset.contains('spacestationdamaged') ||
                newAsset.contains('stationdamaged');
            final int newHp = resetIsRock ? _getMaxHitPoints(random) : 1;
            object.hitPoints = newHp;
            object.maxHitPoints = newHp;
          }
        }
      }

      if (_cards.droneRadius > 0 && !_isEnding && !_preRun) {
        // On/off cycle: her frame delta hesabı yerine sabit ~16ms (60fps)
        _droneActiveAccum += 0.016;
        if (_droneActiveAccum >= 5.0) {
          _droneActiveAccum = 0.0;
          _droneVisible = !_droneVisible;
        }
      }
      // === DRONE: nesnelere doğru git ve topla / tara ===
      if (_cards.droneRadius > 0 && _droneVisible && !_isEnding && !_preRun) {
        final dScreenW = MediaQuery.of(context).size.width;
        final dScreenH = MediaQuery.of(context).size.height;
        final droneRadiusNorm = _cards.droneRadius / dScreenW;
        for (final obj in _fallingObjects) {
          if (obj.yPosition < -0.05 || obj.yPosition > 1.0) continue;
          final dx = obj.xPosition - _podPositionX;
          const podCY = 0.85;
          final dyRaw = (obj.yPosition - podCY) * dScreenW / dScreenH;
          final dist = sqrt(dx * dx + dyRaw * dyRaw);
          if (dist > droneRadiusNorm) continue;
          final p = obj.assetPath;
          final isDangerObj =
              p.endsWith('gray-rock.png') ||
              p.endsWith('rock.png') ||
              p.contains('spacestationdamaged') ||
              p.contains('stationdamaged');
          if (isDangerObj) {
            if (_cards.droneShootsAt) {
              obj.hitPoints -= 1;
              if (obj.hitPoints <= 0) {
                try {
                  spawnShatterOverlay(
                    context,
                    position: Offset(
                      dScreenW * obj.xPosition,
                      dScreenH * obj.yPosition,
                    ),
                    count: 10,
                  );
                } catch (_) {}

                _explodeObject(obj);
                _shakeScreen(2.0);

                // Reset as rock (not diamond) to keep diamond count normal
                obj.yPosition = -0.3;
                obj.xPosition = _safeRandomX(random);
                obj.rotationSpeed =
                    (0.01 + random.nextDouble() * 0.04) *
                    (random.nextBool() ? 1 : -1);
                const droneRockReset = [
                  'assets/images/level-assets/gray-rock.png',
                  'assets/images/level-assets/rock.png',
                ];
                obj.assetPath =
                    droneRockReset[random.nextInt(droneRockReset.length)];
                final drHp = _getMaxHitPoints(random);
                obj.hitPoints = drHp;
                obj.maxHitPoints = drHp;
              }
            }
          } else {
            int reward = 5;
            if (p.contains('red')) {
              reward = 15;
            } else if (p.contains('blue') || p.contains('accent')) {
              reward = 12;
            } else if (p.contains('orange')) {
              reward = 10;
            } else if (p.contains('box')) {
              reward = 150;
            } else if (p.contains('station')) {
              reward = 100;
            }
            final int collected = (reward * _cards.coinMultiplier).round();
            _coins += collected;
            _taskRefresh++;
            AudioService().playSound('collect');
            try {
              _showFloatingText(
                dScreenW * obj.xPosition,
                dScreenH * obj.yPosition,
                '+$collected',
              );
            } catch (_) {}
            obj.yPosition = -0.2;
            obj.xPosition = _safeRandomX(random);
            obj.rotationSpeed =
                (0.01 + random.nextDouble() * 0.04) *
                (random.nextBool() ? 1 : -1);
            const droneReset = [
              'assets/images/level-assets/blue-diamond.png',
              'assets/images/level-assets/orange-diamond.png',
              'assets/images/level-assets/red-diamond.png',
            ];
            obj.assetPath = droneReset[random.nextInt(droneReset.length)];
            obj.hitPoints = 1;
            obj.maxHitPoints = 1;
          }
        }
      }
      // Drone hedef pozisyonlarını güncelle (en yakın nesnelere doğru)
      if (_cards.droneRadius > 0 && _droneVisible && !_isEnding) {
        _droneAngle += 0.04;
        final dSW = MediaQuery.of(context).size.width;
        final dSH = MediaQuery.of(context).size.height;
        final podPX = dSW * _podPositionX + 25;
        final podPY = dSH - 90.0;
        final count = _cards.droneCount;

        // Ekrandaki görünür nesneleri mesafeye göre sırala
        final visibleObjs = _fallingObjects
            .where((o) => o.yPosition > -0.05 && o.yPosition < 0.95)
            .toList();
        visibleObjs.sort((a, b) {
          final dA =
              (a.xPosition - _podPositionX).abs() + (a.yPosition - 0.85).abs();
          final dB =
              (b.xPosition - _podPositionX).abs() + (b.yPosition - 0.85).abs();
          return dA.compareTo(dB);
        });

        // Önceki pozisyonları kaydet (smooth interpolation için)
        final prevPositions = List<Offset>.from(_dronePositions);
        _dronePositions.clear();
        final usedIndices = <int>{};
        for (int i = 0; i < count; i++) {
          if (i < visibleObjs.length) {
            // Her drone farklı bir nesneye gitsin
            int targetIdx = -1;
            for (int j = 0; j < visibleObjs.length; j++) {
              if (!usedIndices.contains(j)) {
                targetIdx = j;
                usedIndices.add(j);
                break;
              }
            }
            if (targetIdx >= 0) {
              final target = visibleObjs[targetIdx];
              final tx = dSW * target.xPosition + 37.5;
              final ty = dSH * target.yPosition + 37.5;
              // Smooth interpolation toward target
              final prevX = (i < prevPositions.length)
                  ? prevPositions[i].dx
                  : podPX;
              final prevY = (i < prevPositions.length)
                  ? prevPositions[i].dy
                  : podPY;
              _dronePositions.add(
                Offset(
                  prevX + (tx - prevX) * 0.06,
                  prevY + (ty - prevY) * 0.06,
                ),
              );
            } else {
              _dronePositions.add(Offset(podPX, podPY));
            }
          } else {
            // Nesne yoksa pod etrafında orbit
            final angle = _droneAngle + (2 * pi * i / count);
            _dronePositions.add(
              Offset(podPX + cos(angle) * 40, podPY + sin(angle) * 14),
            );
          }
        }
      }
    } // end if (!bossActive) — falling objects & drone

    // === WEAPON: auto-fire bullets & collision with dangerous rocks ===
    // (çalışır hem normal hem boss savaşı sırasında, diyalog/giriş anları hariç)

    if (_bullets.isNotEmpty) {
      final bulletsToRemove = <Bullet>[];
      for (final bullet in _bullets) {
        bullet.yPosition -= bullet.speed;
        if (bullet.yPosition < -0.12) {
          bulletsToRemove.add(bullet);
          continue;
        }
        for (final obj in _fallingObjects) {
          final p = obj.assetPath;
          final isDangerRock =
              p.endsWith('gray-rock.png') ||
              p.endsWith('rock.png') ||
              p.contains('spacestationdamaged') ||
              p.contains('stationdamaged');
          if (!isDangerRock) continue;
          if ((bullet.xPosition - obj.xPosition).abs() < 0.09 &&
              (bullet.yPosition - obj.yPosition).abs() < 0.09) {
            // Hit the rock — decrement hitPoints
            obj.hitPoints--;
            bulletsToRemove.add(bullet);
            _vfx.hit(
              Offset(
                _screenSize.width * bullet.xPosition,
                _screenSize.height * bullet.yPosition,
              ),
              _bulletColor(bullet.type),
            );
            // Mermi isabet hasarını göster
            try {
              final media = MediaQuery.of(context).size;
              _showFloatingText(
                media.width * bullet.xPosition,
                media.height * bullet.yPosition,
                '-${bullet.damage}',
              );
            } catch (_) {}
            if (obj.hitPoints <= 0) {
              // Rock fully destroyed!
              try {
                final media = MediaQuery.of(context).size;
                spawnShatterOverlay(
                  context,
                  position: Offset(
                    media.width * obj.xPosition,
                    media.height * obj.yPosition,
                  ),
                  count: 14,
                );
              } catch (_) {}
              AudioService().playSound('achievement');
              _explodeObject(obj);
              _shakeScreen(3.0);
              // Award coins: 3-5 for normal, or maxHitPoints for HP rocks
              int rockCoinReward = 0;
              if (obj.maxHitPoints > 1) {
                rockCoinReward = obj.maxHitPoints;
              } else {
                rockCoinReward = 3 + random.nextInt(3); // 3-5
              }
              if (rockCoinReward > 0) {
                _setState_(() {
                  _coins += rockCoinReward;
                });
                // Floating text for coin reward
                try {
                  final media = MediaQuery.of(context).size;
                  _showFloatingText(
                    media.width * obj.xPosition,
                    media.height * obj.yPosition,
                    '+$rockCoinReward',
                  );
                } catch (_) {}
              }
              // Reset rock to top as a NEW rock (not diamond) to keep diamond count normal
              obj.yPosition = -0.3;
              obj.xPosition = _safeRandomX(random);
              obj.rotationSpeed =
                  (0.01 + random.nextDouble() * 0.04) *
                  (random.nextBool() ? 1 : -1);
              const rockResetAssets = [
                'assets/images/level-assets/gray-rock.png',
                'assets/images/level-assets/rock.png',
              ];
              obj.assetPath =
                  rockResetAssets[random.nextInt(rockResetAssets.length)];
              final newHp = _getMaxHitPoints(random);
              obj.hitPoints = newHp;
              obj.maxHitPoints = newHp;
            } else {
              // Hit but still alive — small shatter effect only
              try {
                final media = MediaQuery.of(context).size;
                spawnShatterOverlay(
                  context,
                  position: Offset(
                    media.width * obj.xPosition,
                    media.height * obj.yPosition,
                  ),
                  count: 5,
                );
              } catch (_) {}
            }
            break;
          }
        }
      }
      if (bulletsToRemove.isNotEmpty) {
        _setState_(() {
          _bullets.removeWhere((b) => bulletsToRemove.contains(b));
        });
      }
    }

    // === ROCKET LAUNCHER ===
    if (_rocketLevel >= 1 && !_isEnding && !_preRun) {
      _rocketFrameCount++;
      // ~60fps * 20s = 1200 frames
      if (_rocketFrameCount % 1200 == 0) {
        // Pod'un ekran konumundan roket fırlat
        final screenH = MediaQuery.of(context).size.height;
        final spawnY = (screenH - 130) / screenH;
        _setState_(() {
          _rockets.add(
            Rocket(
              xPosition: _podPositionX,
              yPosition: spawnY,
              targetY: 0.35, // ekranın ortasına doğru
            ),
          );
        });
      }

      // Move rockets upward & check explosion
      if (_rockets.isNotEmpty) {
        final rocketsToRemove = <Rocket>[];
        for (final rocket in _rockets) {
          rocket.yPosition -= rocket.speed;
          _vfx.rocketTrail(
            Offset(
              _screenSize.width * rocket.xPosition,
              _screenSize.height * rocket.yPosition + 26,
            ),
          );
          // Hedefe ulaştıysa patlat
          if (rocket.yPosition <= rocket.targetY) {
            rocketsToRemove.add(rocket);
            // Patlama GIF efekti
            final explosionId = _nextUniqueId++;
            _setState_(() {
              _rocketExplosions.add(
                RocketExplosion(
                  id: explosionId,
                  xPosition: rocket.xPosition,
                  yPosition: rocket.targetY,
                ),
              );
            });
            // 1500ms sonra GIF'i kaldır
            Future.delayed(const Duration(milliseconds: 1500), () {
              if (mounted) {
                _setState_(() {
                  _rocketExplosions.removeWhere((e) => e.id == explosionId);
                });
              }
            });
            AudioService().playSound('achievement');
            _spawnRockExplosion(rocket.xPosition, rocket.targetY, scale: 2.2);
            _shakeScreen(9.0);
            // Patlama yarıçapındaki kayaları yok et
            final double blastRadius =
                0.25 + _rocketLevel * 0.10; // L1=0.35, L2=0.45, L3=0.55
            for (final obj in _fallingObjects) {
              final p = obj.assetPath;
              final isDangerRock =
                  p.endsWith('gray-rock.png') ||
                  p.endsWith('rock.png') ||
                  p.contains('spacestationdamaged') ||
                  p.contains('stationdamaged');
              if (!isDangerRock) continue;
              final dx = obj.xPosition - rocket.xPosition;
              final dy = obj.yPosition - rocket.targetY;
              if (dx * dx + dy * dy <= blastRadius * blastRadius) {
                // Kaya yok edildi
                _explodeObject(obj, scale: 0.8);
                try {
                  final media = MediaQuery.of(context).size;
                  spawnShatterOverlay(
                    context,
                    position: Offset(
                      media.width * obj.xPosition,
                      media.height * obj.yPosition,
                    ),
                    count: 14,
                  );
                  // Roket hasarını göster
                  _showFloatingText(
                    media.width * obj.xPosition,
                    media.height * obj.yPosition,
                    '-${obj.maxHitPoints}',
                  );
                } catch (_) {}
                // Coin ödülü
                int rockCoinReward = 0;
                if (_currentReach >= 1500) {
                  rockCoinReward = 40 + random.nextInt(41);
                } else if (_currentReach >= 1000) {
                  rockCoinReward = 20 + random.nextInt(21);
                } else if (_currentReach >= 500) {
                  rockCoinReward = 10 + random.nextInt(11);
                }
                if (rockCoinReward > 0) {
                  _setState_(() => _coins += rockCoinReward);
                }
                // Kayayı sıfırla
                obj.yPosition = -0.3;
                obj.xPosition = _safeRandomX(random);
                obj.rotationSpeed =
                    (0.01 + random.nextDouble() * 0.04) *
                    (random.nextBool() ? 1 : -1);
                const rockAssets = [
                  'assets/images/level-assets/gray-rock.png',
                  'assets/images/level-assets/rock.png',
                ];
                obj.assetPath = rockAssets[random.nextInt(rockAssets.length)];
                final newHp = _getMaxHitPoints(random);
                obj.hitPoints = newHp;
                obj.maxHitPoints = newHp;
              }
            }
          }
        }
        if (rocketsToRemove.isNotEmpty) {
          _setState_(() {
            _rockets.removeWhere((r) => rocketsToRemove.contains(r));
          });
        }
      }
    }

    // Extra meteor spawning when weapon is active and km >= 500 (or HIZ > 35 from 0 km)
    if (_weaponLevel >= 1 &&
        (_speedUpgradeLevel > 25 || _currentReach >= 300) &&
        !_isEnding &&
        _bossPhase == BossPhase.inactive) {
      _extraRockFrameCount++;
      final int spawnInterval = _currentReach >= 1500
          ? 60
          : _currentReach >= 1000
          ? 80
          : _currentReach >= 500
          ? 100
          : 120;
      if (_extraRockFrameCount % spawnInterval == 0) {
        final int maxExtra = _currentReach >= 1500
            ? 4
            : _currentReach >= 1000
            ? 3
            : _currentReach >= 500
            ? 2
            : 1;
        final rockAssets = [
          'assets/images/level-assets/gray-rock.png',
          'assets/images/level-assets/rock.png',
        ];
        for (int r = 0; r < maxExtra && _fallingObjects.length < 12; r++) {
          final hp = _getMaxHitPoints(random);
          _setState_(() {
            _fallingObjects.add(
              FallingObject(
                assetPath: rockAssets[random.nextInt(rockAssets.length)],
                xPosition: _safeRandomX(random),
                yPosition: -(0.05 + random.nextDouble() * 0.25),
                fallSpeed:
                    0.001 + random.nextDouble() * 0.001, // 0.001-0.002 (slower)
                hitPoints: hp,
                maxHitPoints: hp,
                rotationSpeed:
                    (0.01 + random.nextDouble() * 0.04) *
                    (random.nextBool() ? 1 : -1),
              ),
            );
          });
        }
      }
    }

    // Slow down star particles progressively when requested
    if (_stopStars) {
      _particleSpeed = (_particleSpeed - 0.06).clamp(0.0, 1.0);
    }

    // === ENEMY FORMATION: spawn + update + collision ===
    if (!bossActive &&
        !_isEnding &&
        !_preRun &&
        !_podDead &&
        _weaponLevel >= 1) {
      // Zamanlayıcı tabanlı formasyon spawn (5-7 saniye araşı)
      _formationSpawnTimer += 0.016;
      if (_formationSpawnTimer >= _nextFormationDelay &&
          (_enemyFormation == null || !_enemyFormation!.isActive)) {
        _setState_(() {
          _enemyFormation = EnemyFormationSystem.random();
          _formationSpawnTimer = 0.0;
          _nextFormationDelay = 5.0 + random.nextDouble() * 2.0;
        });
      }

      if (_enemyFormation != null) {
        // Güncelle (16ms sabit delta ≈ 60fps)
        _enemyFormation!.update(0.016);

        // Ekrandan çıktıysa temizle
        if (_enemyFormation!.isOffScreen || !_enemyFormation!.isActive) {
          _setState_(() => _enemyFormation = null);
        } else {
          final screenW = MediaQuery.of(context).size.width;
          // Pod ile çarpışma kontrolü
          final hits = _enemyFormation!.checkPodCollision(
            podCenterX: _podPositionX,
            podCenterY: 0.88, // pod ekranın alt kısmında sabit
            podNormalizedRadius: 32.0 / screenW,
          );
          if (hits.isNotEmpty && !endNow) {
            _shakeScreen(10.0);
            for (final h in hits) {
              h.takeDamage(h.config.hp); // ani ölüm
              _spawnRockExplosion(h.x, h.y, scale: 1.5);
              spawnShatterOverlay(
                context,
                position: Offset(
                  screenW * h.x,
                  MediaQuery.of(context).size.height * h.y,
                ),
                count: 10,
              );
            }
            AudioService().playSound('fail');
            endNow = true;
          }

          // Mermi-düşman çarpışması
          final enemyBulletsToRemove = <Bullet>[];
          for (final bullet in _bullets) {
            final hit = _enemyFormation!.checkBulletCollision(
              bulletX: bullet.xPosition,
              bulletY: bullet.yPosition,
              screenWidth: screenW,
              bulletDamage: bullet.damage,
            );
            if (hit != null) {
              enemyBulletsToRemove.add(bullet);
              _vfx.hit(
                Offset(
                  _screenSize.width * bullet.xPosition,
                  _screenSize.height * bullet.yPosition,
                ),
                _bulletColor(bullet.type),
              );
              if (!hit.isAlive) {
                _spawnRockExplosion(hit.x, hit.y, scale: 1.15);
                _shakeScreen(2.5);
                _setState_(() {
                  _coins += 5;
                });
              }
            }
          }
          if (enemyBulletsToRemove.isNotEmpty) {
            _setState_(() {
              _bullets.removeWhere((b) => enemyBulletsToRemove.contains(b));
            });
          }

          // High-tip düşman mermilerinin pod çarpışması
          if (_enemyFormation!.isHighType &&
              _enemyFormation!.enemyBullets.isNotEmpty) {
            const double podHalfNorm = 24.0 / 400.0; // ~pod yarıçapı normalize
            final bool hit = _enemyFormation!.enemyBullets.any(
              (eb) =>
                  (eb.x - _podPositionX).abs() < podHalfNorm &&
                  eb.y > 0.82 &&
                  eb.y < 0.96,
            );
            if (hit && !endNow) {
              _spawnRockExplosion(_podPositionX, 0.88);
              if (_shieldController != null && _shieldController!.consume()) {
                LivesDataService.consumeShieldToday();
                _enemyFormation!.enemyBullets.clear();
                _triggerPodHitFlash();
              } else {
                AudioService().playSound('fail');
                endNow = true;
              }
            }
          }
        }
      }
    }

    if (endNow) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _endGame();
      });
    }
  }

  void _tryFire() {
    final bool bossDialoguePause =
        _bossPhase == BossPhase.entering ||
        _bossPhase == BossPhase.dialogue ||
        _bossPhase == BossPhase.fightEntry;
    if (_weaponLevel < 1 || _isEnding || _preRun || bossDialoguePause || _podDead) return;

    _bulletFrameCount++;
    if (_bulletFrameCount - _lastFireFrame < 20) return;
    _lastFireFrame = _bulletFrameCount;

    final screenH = MediaQuery.of(context).size.height;
    final spawnY = (screenH - 130) / screenH;
    _lastFiredLeft = !_lastFiredLeft;
    final int wsLevel = _cards.has(CardId.weaponStorm)
        ? _cards.levelOf(CardId.weaponStorm)
        : 0;
    final (:int damage, :bool isCrit) = _calcBulletDamage();
    final int bulletDmg = damage;
    final int firstNew = _bullets.length;
    _setState_(() {
      _bullets.add(
        Bullet(
          xPosition: _lastFiredLeft ? _podPositionX - 0.03 : _podPositionX + 0.03,
          yPosition: spawnY,
          type: 'blue',
          damage: bulletDmg,
          isCrit: isCrit,
        ),
      );
      if (wsLevel >= 1) {
        _bullets.add(
          Bullet(
            xPosition: _lastFiredLeft ? _podPositionX - 0.06 : _podPositionX + 0.06,
            yPosition: spawnY,
            type: 'green',
            damage: bulletDmg,
            isCrit: isCrit,
          ),
        );
      }
      if (wsLevel >= 2) {
        _bullets.add(
          Bullet(
            xPosition: _lastFiredLeft ? _podPositionX - 0.09 : _podPositionX + 0.09,
            yPosition: spawnY,
            speed: 0.016,
            type: 'red',
            damage: bulletDmg,
            isCrit: isCrit,
          ),
        );
      }
      if (wsLevel >= 3) {
        _bullets.add(
          Bullet(
            xPosition: _lastFiredLeft ? _podPositionX - 0.13 : _podPositionX + 0.13,
            yPosition: spawnY,
            type: 'purple',
            damage: bulletDmg,
            isCrit: isCrit,
          ),
        );
      }
      if (wsLevel >= 4) {
        _bullets.add(
          Bullet(
            xPosition: _podPositionX - 0.17,
            yPosition: spawnY,
            type: 'orange',
            damage: bulletDmg,
            isCrit: isCrit,
          ),
        );
        _bullets.add(
          Bullet(
            xPosition: _podPositionX + 0.17,
            yPosition: spawnY,
            type: 'orange',
            damage: bulletDmg,
            isCrit: isCrit,
          ),
        );
      }
    });
    for (int i = firstNew; i < _bullets.length; i++) {
      final b = _bullets[i];
      _vfx.muzzle(
        Offset(_screenSize.width * b.xPosition, _screenSize.height * b.yPosition),
        _bulletColor(b.type),
      );
    }
  }
}
