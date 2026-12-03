part of 'game_screen.dart';

extension _GameScreenCardExt on _GameScreenState {
  void _spawnRockExplosion(double xPosition, double yPosition) {
    final explosionId = _nextUniqueId++;
    _setState_(() {
      _rockExplosions.add({'x': xPosition, 'y': yPosition, 'id': explosionId});
    });

    Future.delayed(const Duration(milliseconds: 900), () {
      if (!mounted) return;
      _setState_(() {
        _rockExplosions.removeWhere((e) => e['id'] == explosionId);
      });
    });
  }

  void _triggerCardSelection() {
    // Oyunu dondur
    _reachTicker?.stop();
    try {
      _fallingController.stop();
    } catch (_) {}
    try {
      _movementTimer.cancel();
    } catch (_) {}

    // 3 rastgele kart seç (max seviyeye ulaşmamış olanlar)
    final available = allPowerCards
        .where((c) => !_cards.isMaxLevel(c.id))
        .where((c) => !(c.id == CardId.weaponStorm && _weaponLevel < 1))
        .toList();
    available.shuffle(Random());
    final offered = available.take(3).toList();

    if (offered.isEmpty) {
      // Tüm kartlar max — devam et
      _resumeAfterCard();
      return;
    }

    _setState_(() {
      _offeredCards = offered;
      _showCardSelection = true;
    });
  }

  void _onCardPicked(CardId id) {
    _cards.pickCard(id);
    _setState_(() => _showCardSelection = false);
    _resumeAfterCard();
  }

  void _resumeAfterCard() {
    _lastReachElapsed = Duration.zero;
    _reachTicker?.start();
    try {
      _fallingController.repeat();
    } catch (_) {}
    _startPodMovement();
  }

  void _pauseForTaskModal() {
    if (_taskModalOpen ||
        _showLevelOver ||
        _showCardSelection ||
        _showRefuelOffer) {
      return;
    }

    _taskModalOpen = true;
    _reachTicker?.stop();
    try {
      _fallingController.stop();
    } catch (_) {}
    try {
      _movementTimer.cancel();
    } catch (_) {}
  }

  void _resumeAfterTaskModal() {
    if (!_taskModalOpen) return;
    _taskModalOpen = false;
    if (_showLevelOver || _showCardSelection || _showRefuelOffer || _preRun) {
      return;
    }

    _lastReachElapsed = Duration.zero;
    _reachTicker?.start();
    try {
      _fallingController.repeat();
    } catch (_) {}
    _startPodMovement();
  }

  void _useActiveCard(CardId id) {
    if (!_cards.isReady(id)) return;
    final lvl = _cards.levelOf(id);
    if (lvl == 0) return;
    final def = allPowerCards.firstWhere((c) => c.id == id);
    final val = def.levelValues[lvl - 1];
    final now = DateTime.now().millisecondsSinceEpoch;

    _cards.useActive(id);

    switch (id) {
      case CardId.energyWave:
        // Görsel patlama efekti + ses
        debugPrint(
          '⚡ EnergyWave tetiklendi! lvl=$lvl, val=$val, nesneSayisi=${_fallingObjects.length}',
        );
        AudioService().playSound('achievement');
        _shakeScreen(8.0);
        try {
          final media = MediaQuery.of(context).size;
          // Ekrandaki her nesne için shatter efekti
          for (final o in _fallingObjects) {
            if (o.yPosition > -0.05 && o.yPosition < 1.0) {
              try {
                spawnShatterOverlay(
                  context,
                  position: Offset(
                    media.width * o.xPosition,
                    media.height * o.yPosition,
                  ),
                  count: 10,
                );
              } catch (_) {}
            }
          }
          // Ekranın ortasından floating text
          _showFloatingText(
            media.width * 0.5,
            media.height * 0.4,
            lvl >= 2 ? '⚡ +${val.toInt()} coin' : '⚡ WAVE!',
          );
        } catch (_) {}
        _setState_(() {
          for (final o in _fallingObjects) {
            o.yPosition =
                -1.0; // Ekranın çok üstüne at (geri düşmesi zaman alır)
          }
          if (val.toInt() > 0) _coins += val.toInt();
          if (lvl >= 5) {
            _cards.spawnBlockEndsAt = now + 5000;
          }
        });
        break;

      case CardId.timeSlow:
        final durationMs = (val * 1000).toInt();
        _setState_(() {
          _cards.timeSlowEndsAt = now + durationMs;
        });
        break;

      case CardId.emergencyFuel:
        _setState_(() {
          _fuelPercent = (_fuelPercent + val).clamp(0.0, 1.0);
        });
        break;

      case CardId.weaponStorm:
        final durationMs = (val * 1000).toInt();
        _setState_(() {
          _cards.weaponStormEndsAt = now + durationMs;
        });
        break;

      case CardId.goldRain:
        _setState_(() {
          _coins += val.toInt();
          if (lvl >= 5) _cards.goldRainUltraActive = true;
        });
        break;

      default:
        break;
    }
    _setState_(() {});
  }

  Widget _buildActiveCardButton(PowerCardDef card) {
    final ready = _cards.isReady(card.id);
    final cd = _cards.cooldowns[card.id] ?? 0.0;
    final def = allPowerCards.firstWhere((c) => c.id == card.id);
    final lvl = (_cards.levelOf(card.id) - 1).clamp(0, 4);
    final maxCd = def.cooldowns.isNotEmpty ? def.cooldowns[lvl] : 1.0;
    final progress = maxCd > 0 ? 1.0 - (cd / maxCd) : 1.0;
    const accent = Color(0xFFFF6B35);

    return GestureDetector(
      onTap: () {
        if (ready) _useActiveCard(card.id);
      },
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: ready ? 1.0 : 0.55,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 40,
              height: 40,
              child: Stack(
                children: [
                  // Background circle
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFF001525).withValues(alpha: 0.90),
                      border: Border.all(
                        color: ready
                            ? accent.withValues(alpha: 0.90)
                            : accent.withValues(alpha: 0.30),
                        width: 1.5,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        card.emoji,
                        style: const TextStyle(fontSize: 18),
                      ),
                    ),
                  ),
                  // Cooldown arc
                  if (!ready)
                    SizedBox(
                      width: 40,
                      height: 40,
                      child: CircularProgressIndicator(
                        value: progress,
                        strokeWidth: 3,
                        backgroundColor: Colors.transparent,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          accent.withValues(alpha: 0.65),
                        ),
                      ),
                    ),
                  // Cooldown seconds label
                  if (!ready)
                    Positioned.fill(
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            '${cd.ceil()}',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'L${lvl + 1}',
              style: TextStyle(
                color: accent,
                fontSize: 9,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _passiveEffectText(PowerCardDef card, int lvl) {
    final isUltra = lvl >= 5;
    switch (card.id) {
      case CardId.fuelEfficiency:
        return isUltra ? '∞' : '-${(card.levelValues[lvl - 1] * 100).toInt()}%';
      case CardId.drone:
        return '${_cards.droneCount}x';
      case CardId.doubleEarnings:
        final m = card.levelValues[lvl - 1];
        return '${m % 1 == 0 ? m.toInt() : m}x';
      case CardId.shieldRegen:
        if (isUltra) return '∞';
        // Kalkan aktifse "✓", yoksa kalan süreyi göster
        if (_shieldController != null && !_shieldController!.isAvailable) {
          final speedMult = 1.0 + card.levelValues[lvl - 1];
          final totalTime = 30.0 / speedMult;
          final remaining = (totalTime - _shieldRegenAccum).clamp(
            0.0,
            totalTime,
          );
          return '${remaining.ceil()}s';
        }
        return '🛡️✓';
      case CardId.luckField:
        return isUltra
            ? '⛽30s'
            : '+${(card.levelValues[lvl - 1] * 100).toInt()}%';
      default:
        return 'L$lvl';
    }
  }

  Widget _buildPassiveCardBadge(PowerCardDef card) {
    final lvl = _cards.levelOf(card.id);
    final isUltra = lvl >= 5;
    final Color color = isUltra ? const Color(0xFFFFD700) : Colors.cyanAccent;
    final effectText = _passiveEffectText(card, lvl);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFF001525).withValues(alpha: 0.90),
            border: Border.all(
              color: color.withValues(alpha: 0.75),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(color: color.withValues(alpha: 0.25), blurRadius: 8),
            ],
          ),
          child: Center(
            child: Text(card.emoji, style: const TextStyle(fontSize: 18)),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          effectText,
          style: TextStyle(
            color: color,
            fontSize: 9,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildDrones() {
    if (!_droneVisible) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        final screenW = constraints.maxWidth;
        final screenH = constraints.maxHeight;
        final count = _cards.droneCount;

        // Her drone en yakın nesneye doğru hareket eder
        // _dronePositions güncellenmemiş veya eksikse pod pozisyonunu kullan
        final podX = screenW * _podPositionX + 25;
        final podY = screenH - 90.0;

        return Stack(
          children: List.generate(count, (i) {
            double dx, dy;
            if (i < _dronePositions.length) {
              dx = _dronePositions[i].dx;
              dy = _dronePositions[i].dy;
            } else {
              // Fallback: pod etrafı
              final angle = _droneAngle + (2 * pi * i / count);
              dx = podX + cos(angle) * 40;
              dy = podY + sin(angle) * 14;
            }
            return Positioned(
              left: dx - 28,
              top: dy - 28,
              child: SizedBox(
                width: 56,
                height: 56,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Image.asset(
                      'assets/images/level-assets/military-drone.png',
                      width: 56,
                      height: 56,
                    ),
                    // Polis lambası efekti
                    Positioned(
                      top: 0,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 5,
                            height: 5,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: sin(_droneAngle * 6) > 0
                                  ? Colors.red
                                  : Colors.red.withValues(alpha: 0.15),
                              boxShadow: sin(_droneAngle * 6) > 0
                                  ? [
                                      BoxShadow(
                                        color: Colors.red,
                                        blurRadius: 8,
                                        spreadRadius: 2,
                                      ),
                                    ]
                                  : [],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            width: 5,
                            height: 5,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: sin(_droneAngle * 6) <= 0
                                  ? Colors.blue
                                  : Colors.blue.withValues(alpha: 0.15),
                              boxShadow: sin(_droneAngle * 6) <= 0
                                  ? [
                                      BoxShadow(
                                        color: Colors.blue,
                                        blurRadius: 8,
                                        spreadRadius: 2,
                                      ),
                                    ]
                                  : [],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        );
      },
    );
  }

  // Returns hit points for a newly spawned rock.
  // If HIZ upgrade level > 35, HP system is always active from 0 km.
  // Otherwise HP system activates at 500 km (original behavior).
}
