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
        // Center-to-center box test against the (screen-scaled) ship.
        // Collectibles get a little extra reach so they are easy to grab.
        final objC = _objCenterPx(object);
        final podC = _podCenter();
        final double objH = objW * _objAspect(path);
        final double extra = isDanger ? 0.0 : 10.0;
        final double reachX = objW * 0.42 + _shipWidth * 0.40 + extra;
        final double reachY = objH * 0.42 + _shipWidth * 0.38 + extra;

        if (!_podDead &&
            !_endSequenceStarted &&
            (objC.dx - podC.dx).abs() < reachX &&
            (objC.dy - podC.dy).abs() < reachY) {
          if (isDanger) {
            // Kalkan varsa hasarı kalkan canından, yoksa gövde canından düş
            // ve nesneyi sıfırla. Gemi ancak gövde canı bitince patlar.
            final isStation = path.contains('station');
            if (_shieldTakeHit(isStation ? 50 : 34, objC) ||
                _hullHit(isStation ? 40 : 25, objC)) {
              // Nesne kalkana çarptığı yerde patlar, sonra sıfırlanır.
              _explodeObject(object, scale: 1.1);
              object.yPosition = -0.2;
              object.xPosition = _safeRandomX(random);
              object.rotationSpeed =
                  (0.01 + random.nextDouble() * 0.04) *
                  (random.nextBool() ? 1 : -1);
              _triggerPodHitFlash();
              _shakeScreen(4.0);
              continue;
            }
            // Kalkan yoksa oyunu bitir: nesne ve gemi patlar
            _explodeObject(object, scale: 1.2);
            // Patlayan nesneyi sahneden kaldır (bir daha çizilmesin/çarpmasın)
            object.yPosition = 3.0;
            object.fallSpeed = 0;
            _destroyShip();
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
          final pickAt = _objCenterPx(object);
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
            if (mounted) _pickupFx(pickAt, path, '+Yakıt');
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

          if (finalReward > 0) _pickupFx(pickAt, path, '+$finalReward');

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
            // Hit the rock — decrement hitPoints (chain laser destroys it
            // outright and jumps on to nearby targets)
            final isChain = bullet.type == 'chain';
            obj.hitPoints -= isChain ? 999 : 1;
            bulletsToRemove.add(bullet);
            if (isChain) {
              _chainZap(_objCenterPx(obj), bullet.damage, obj);
            }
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
              AudioService().playSound('achievement');
              _explodeObject(obj);
              _maybeDropHeal(_objCenterPx(obj), 0.10);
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
          // Kavisli fırlatma: roket yana doğru çıkıp hedefe kıvrılır.
          final side = random.nextBool() ? 1.0 : -1.0;
          _rockets.add(
            Rocket(
              xPosition: _podPositionX + 12 / _screenSize.width,
              yPosition: spawnY,
              targetY: 0.35, // hedef yoksa ekranın ortasında patlar
              angle: side * (0.7 + random.nextDouble() * 0.4),
              wobblePhase: random.nextDouble() * pi * 2,
            ),
          );
        });
      }

      // Move rockets upward & check explosion
      if (_rockets.isNotEmpty) {
        final rocketsToRemove = <Rocket>[];
        for (final rocket in _rockets) {
          final bool boom = _steerRocket(rocket);
          _vfx.rocketTrail(_rocketTail(rocket));
          // Hedefe ulaştıysa patlat
          if (boom) {
            rocketsToRemove.add(rocket);
            // Patlama GIF efekti
            final explosionId = _nextUniqueId++;
            _setState_(() {
              _rocketExplosions.add(
                RocketExplosion(
                  id: explosionId,
                  xPosition: rocket.xPosition,
                  yPosition: rocket.yPosition,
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
            _spawnRockExplosion(rocket.xPosition, rocket.yPosition, scale: 2.2);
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
              final dy = obj.yPosition - rocket.yPosition;
              if (dx * dx + dy * dy <= blastRadius * blastRadius) {
                // Kaya yok edildi
                _explodeObject(obj, scale: 0.8);
                _maybeDropHeal(_objCenterPx(obj), 0.10);
                try {
                  final media = MediaQuery.of(context).size;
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
            // Kaçan as gemisi de patlamadan hasar alır.
            final ace = _ace;
            if (ace != null) {
              final rp = Offset(
                _screenSize.width * rocket.xPosition,
                _screenSize.height * rocket.yPosition,
              );
              if ((ace.pos - rp).distance < 90 + _rocketLevel * 15) {
                _damageAce(
                  (_calcBulletDamage().damage * 6 + 300).toDouble(),
                  ace.pos,
                );
              }
            }
            // Patlama alanındaki düşman gemileri de yok olur.
            final form = _enemyFormation;
            if (form != null && form.isActive) {
              final double br = 0.12 + _rocketLevel * 0.04;
              for (final e in form.enemies) {
                if (!e.isAlive) continue;
                final dx = e.x - rocket.xPosition;
                final dy = e.y - rocket.yPosition;
                if (dx * dx + dy * dy <= br * br) {
                  e.takeDamage(e.hp);
                  _spawnRockExplosion(e.x, e.y, scale: 1.0);
                  _maybeDropHeal(
                    Offset(_screenSize.width * e.x, _screenSize.height * e.y),
                    0.15,
                  );
                  _setState_(() => _coins += 5);
                }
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
          final podC = _podCenter();
          final hits = _enemyFormation!.checkPodCollision(
            podCenterX: podC.dx / screenW,
            podCenterY: podC.dy / _screenSize.height,
            podNormalizedRadius: (_shipWidth * 0.45 + 12) / screenW,
          );
          if (hits.isNotEmpty && !endNow) {
            for (final h in hits) {
              h.takeDamage(h.config.hp); // ani ölüm
              _spawnRockExplosion(h.x, h.y, scale: 1.2);
            }
            final h0 = hits.first;
            final hitPx =
                Offset(_screenSize.width * h0.x, _screenSize.height * h0.y);
            final blocked = _shieldTakeHit(60.0 * hits.length, hitPx) ||
                _hullHit(40.0 * hits.length, hitPx);
            if (blocked) {
              _triggerPodHitFlash();
            } else {
              _destroyShip();
              AudioService().playSound('fail');
              endNow = true;
            }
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
              if (bullet.type == 'chain') {
                _chainZap(
                  Offset(_screenSize.width * hit.x, _screenSize.height * hit.y),
                  bullet.damage,
                  hit,
                );
              }
              _vfx.hit(
                Offset(
                  _screenSize.width * bullet.xPosition,
                  _screenSize.height * bullet.yPosition,
                ),
                _bulletColor(bullet.type),
              );
              if (!hit.isAlive) {
                _spawnRockExplosion(hit.x, hit.y, scale: 1.15);
                _maybeDropHeal(
                  Offset(_screenSize.width * hit.x, _screenSize.height * hit.y),
                  0.15,
                );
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

          // High-tip düşman lazerlerinin pod / kalkan çarpışması
          if (_enemyFormation != null &&
              _enemyFormation!.isHighType &&
              _enemyFormation!.enemyBullets.isNotEmpty &&
              !endNow) {
            final c = _podCenter();
            final shieldUp = _shieldController?.isAvailable ?? false;
            final rad = _shieldRadius;
            final hitIds = <int>{};
            for (final eb in _enemyFormation!.enemyBullets) {
              final p = Offset(
                _screenSize.width * eb.x,
                _screenSize.height * eb.y,
              );
              final d = p - c;
              final touching = shieldUp
                  ? d.distance < rad
                  : d.dx.abs() < _shipWidth * 0.34 &&
                        d.dy.abs() < _shipWidth * 0.4;
              if (touching) hitIds.add(eb.id);
            }
            if (hitIds.isNotEmpty) {
              final hitBullets = _enemyFormation!.enemyBullets
                  .where((b) => hitIds.contains(b.id))
                  .toList();
              _enemyFormation!.enemyBullets.removeWhere(
                (b) => hitIds.contains(b.id),
              );
              bool shipHit = false;
              for (final eb in hitBullets) {
                final p = Offset(
                  _screenSize.width * eb.x,
                  _screenSize.height * eb.y,
                );
                if (!_shieldTakeHit(25, p) && !_hullHit(15, p)) {
                  shipHit = true;
                  break;
                }
              }
              if (shipHit) {
                _destroyShip();
                AudioService().playSound('fail');
                endNow = true;
              } else {
                _triggerPodHitFlash();
              }
            }
          }
        }
      }
    }

    // Guard drones and ring bombs (also during the boss fight).
    _updateDrones(random);
    _updateRingBombs(random);
    _updateAce(random);
    _updatePickupMotes();
    _updateHeals(random);
    _updateFlameBeam(random);

    if (endNow) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _endGame();
      });
    }
  }
}
