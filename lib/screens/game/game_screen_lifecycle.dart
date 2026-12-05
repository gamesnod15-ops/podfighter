part of 'game_screen.dart';

extension _GameScreenLifecycleExt on _GameScreenState {
  int _getMaxHitPoints(Random rng) {
    if (_weaponLevel < 1) return 1;
    final bool hpAlwaysActive = _speedUpgradeLevel > 35;
    if (!hpAlwaysActive && _currentReach < 500) return 1;
    if (_currentReach < 1000) return 5 + rng.nextInt(6); // 5-10
    if (_currentReach < 1500) return 10 + rng.nextInt(11); // 10-20
    return 20 + rng.nextInt(11); // 20-30
  }

  // Helper to check if food should spawn
  Future<bool> _shouldSpawnFood() async {
    final highestReach = await ProgressDataService.getHighestReach();
    final foodQuestCompleted =
        (await ProgressDataService.getInt('food_1_collected') ?? 0) >= 10 ||
        (await ProgressDataService.getInt('food_1_claimed') ?? 0) > 0;
    final shouldSpawn = highestReach >= 300 && !foodQuestCompleted;
    return shouldSpawn;
  }

  Future<void> _initAsync() async {
    double? goalSystemValue = widget.goalSystem?.currentGoalKm;
    double storageValue = await ProgressDataService.getCurrentGoalKm();
    double reach;
    if (goalSystemValue != null) {
      reach = goalSystemValue;
    } else {
      reach = storageValue;
    }
    _setState_(() {
      _reach = reach.toInt();
    });

    _podPositionX = 0.5;
    _targetPodX = _podPositionX;
    if (!kIsWeb) _adManager.loadRewardedAd();
    _shieldController = ShieldController();
    if (await LivesDataService.isShieldAvailableToday()) {
      _shieldController!.grant();
    }
    if (!await PreferenceDataService.isLevelTutorialShown(1) && mounted) {
      _setState_(() {
        _showLevelTutorial = true;
      });
    }
    // Aktif pod skinini yükle
    final activeSkinId = await StorageService.getActiveSkin();
    if (activeSkinId != null && activeSkinId.isNotEmpty) {
      final allSkins = [
        ...podSkinsForCardType('normal'),
        ...podSkinsForCardType('elementary'),
        ...podSkinsForCardType('supernova'),
        ...podSkinsForCardType('legendary'),
      ];
      final found = allSkins.where((s) => s.id == activeSkinId);
      if (found.isNotEmpty && mounted) {
        _setState_(() {
          _activeSkinAsset = found.first.assetPath;
          _activeSkinId = activeSkinId;
        });
      }
    } else if (mounted) {
      // Boş veya null → varsayılan pod.png
      _setState_(() {
        _activeSkinAsset = null;
        _activeSkinId = null;
      });
    }
    // Silah seviyesini yükle
    final weaponLvl = await UpgradeDataService.getWeaponLevel();
    if (mounted) _setState_(() => _weaponLevel = weaponLvl);
    // Roket fırlatıcı seviyesini yükle
    final rocketLvl = await UpgradeDataService.getRocketLevel();
    if (mounted) _setState_(() => _rocketLevel = rocketLvl);
    // HIZ yükseltme seviyesini yükle
    final speedLvl = await UpgradeDataService.getInt('pod_speed_level');
    if (mounted) _setState_(() => _speedUpgradeLevel = speedLvl);
  }

  Future<void> _startRun() async {
    // avoid double-start
    if (!_preRun) return;
    _setState_(() {
      _preRun = false;
      _introStart = _vfx.time; // ship flies in from the bottom
      _holdDir = 0;
      _firing = false;
      _hull = _GameScreenState._hullMax;
      _hullHitTime = -10;
      _heals.clear();
      _currentReach = 0;
      _currentReachDouble = 0.0;
      _lastQuestReach = 0;
      _fuelPercent = 1.0;
    });

    // Her zaman güncel mesafe hedefini kullan
    double? goalSystemValue = widget.goalSystem?.currentGoalKm;
    double storageValue = await ProgressDataService.getCurrentGoalKm();
    double reach;
    if (goalSystemValue != null) {
      reach = goalSystemValue;
    } else {
      reach = storageValue;
    }

    _setState_(() {
      _reach = reach.toInt();
    });

    // start pod movement
    _startPodMovement();

    // start falling controller
    _fallingController = AnimationController(
      duration: const Duration(milliseconds: 16), // 60fps için frame süresi
      vsync: this,
    )..repeat();

    await _initializeFallingObjects();
    _fallingController.addListener(_updateFallingObjects);

    // Initialize smooth reach progression using a Ticker (delta-time)
    _currentReachDouble = 0.0;

    // Compute a reasonable duration to reach the target (clamped)
    // ~0.25 sec per km → 300km≈75s, 550km≈137s, 1000km≈250s
    _reachDurationSeconds = (_reach / 5.5).clamp(10.0, 250.0);
    _reachSpeedPerSec = _reach / _reachDurationSeconds; // units per second

    _reachTicker = createTicker((elapsed) {
      final delta = elapsed - _lastReachElapsed;
      _lastReachElapsed = elapsed;
      final deltaSeconds = delta.inMilliseconds / 1000.0;
      if (!mounted) return;

      // Boss öncesi temizlik aşaması: kısa bekleme, ardından giriş animasyonu başlar
      if (_weaponLevel >= 1 && _preBossCleanup) {
        _preBossCleanupTimer += deltaSeconds;
        // 0.5 saniyelik temizlik süresinden sonra boss girişini başlat
        if (_preBossCleanupTimer >= 0.5) {
          // Boss animasyon zamanlayıcısını başlat
          _bossAnimTimer?.cancel();
          _bossFrame = 0;
          _bossAnimTimer = Timer.periodic(const Duration(milliseconds: 80), (
            _,
          ) {
            if (mounted) _setState_(() => _bossFrame = (_bossFrame + 1) % 13);
          });
          _setState_(() {
            _preBossCleanup = false;
            _bossY = -0.4; // Ekranın üstünden başla
            _bossPhase = BossPhase.entering; // Boss artık görünür
            _headerVisible = false; // Başlık gizle
            _dialogueIndex = 0;
            try {
              _fallingController.repeat();
            } catch (_) {}
          });
        } else {
          _setState_(() {});
        }
        return;
      }

      // Boss aktifken rota, yakıt ve normal akış durur.
      // Sadece savaş sistemleri _updateFallingObjects içinde çalışmaya devam eder.
      if (_isBossEncounterActive) {
        _cards.tickCooldowns(deltaSeconds);
        return;
      }

      _currentReachDouble += _reachSpeedPerSec * deltaSeconds;

      // FUEL GÜNCELLEME — kart pasif etkisi uygulanır
      final double fuelCapacityKm = (300 + _speedUpgradeLevel * 10).toDouble();
      final double rawDecrement =
          (_reachSpeedPerSec * deltaSeconds) / fuelCapacityKm;
      final double fuelDecrement = rawDecrement * _cards.fuelMultiplier;

      // Cooldown tick
      _cards.tickCooldowns(deltaSeconds);

      // Shield Regen kart etkisi
      final shieldLvl = _cards.levelOf(CardId.shieldRegen);
      if (_shieldController != null && shieldLvl > 0 && shieldLvl < 5) {
        if (_shieldController!.isAvailable) {
          _shieldRegenAccum = 0;
        } else {
          _shieldRegenAccum += deltaSeconds;
          final speedMult =
              1.0 +
              allPowerCards
                  .firstWhere((c) => c.id == CardId.shieldRegen)
                  .levelValues[shieldLvl - 1];
          if (_shieldRegenAccum >= 30.0 / speedMult) {
            _shieldRegenAccum = 0;
            _shieldController!.grant();
          }
        }
      }

      // Luck Field ULTRA: her 30sn garantili yakıt bidonu
      if (_cards.levelOf(CardId.luckField) >= 5 && !_isEnding) {
        _luckUltraAccum += deltaSeconds;
        if (_luckUltraAccum >= 30.0 &&
            _fallingObjects.isNotEmpty &&
            !_fallingObjects.any((o) => o.assetPath == 'fuel_tank')) {
          _luckUltraAccum = 0;
          _fallingObjects.first.assetPath = 'fuel_tank';
          _fallingObjects.first.yPosition = -0.2;
          _fallingObjects.first.xPosition = _safeRandomX(Random());
          _fallingObjects.first.hitPoints = 1;
          _fallingObjects.first.maxHitPoints = 1;
        }
      }

      _setState_(() {
        _fuelPercent = (_fuelPercent - fuelDecrement).clamp(0.0, 1.0);
        _currentReach = _currentReachDouble.toInt();
      });

      // Sadece artan mesafe kadar quest ilerlemesi ekle
      final reachDelta = _currentReach - _lastQuestReach;
      if (reachDelta > 0) {
        ScoreDataService.addAllQuestProgress(reach: _currentReach);
        _lastQuestReach = _currentReach;
      }

      // ── Boss tetikleme: 500km'ye ulaşıldığında başlat (sadece silah aktifse) ───────────────
      if (_weaponLevel >= 1 &&
          _currentReach >= 500 &&
          !_bossTriggered &&
          _bossPhase == BossPhase.inactive &&
          !_preBossCleanup &&
          !_endSequenceStarted &&
          !_showCardSelection) {
        _triggerPreBossCleanup();
      }

      // ── Kart milestone kontrolü ──────────────────────────────────────────
      if (!_showCardSelection && !_showLevelOver && !_endSequenceStarted) {
        final milestone =
            (_currentReach ~/ _GameScreenState._cardMilestoneInterval) *
            _GameScreenState._cardMilestoneInterval;
        if (milestone > 0 && !_cards.usedMilestones.contains(milestone)) {
          _cards.usedMilestones.add(milestone);
          _triggerCardSelection();
        }
      }

      // %20'ye düştüğünde bir kere yakıt satın alma teklifi göster
      if (_fuelPercent <= 0.20 &&
          !_refuelOfferShown &&
          !_endSequenceStarted &&
          !_showCardSelection) {
        _refuelOfferShown = true;
        _pauseForRefuelOffer();
      }

      if (_fuelPercent <= 0 && !_endSequenceStarted) {
        _currentReachDouble = _currentReach.toDouble();
        _startEndSequence();
        return;
      }

      // Oyun sadece fuel bitince biter — mesafe hedefine ulaşmak oyunu bitirmiyor.
    });

    _lastReachElapsed = Duration.zero;
    _reachTicker?.start();
    // grant a free shield at the start of each run
  }

  Future<void> _onPlayAgain() async {
    // Reset run state but keep persistent systems
    _setState_(() {
      _lastQuestReach = 0;
      _currentReach = 0;
      _currentReachDouble = 0.0;
      _coins = 0;
      _showLevelOver = false;
      _fallingObjects.clear();
      _bullets.clear();
      _drones.clear();
      _ringBombs.clear();
      _arcs.clear();
      _bombTimer = 0;
      _droneRespawn = 0;
      _ace = null;
      _pickupMotes.clear();
      _aceTimer = 15;
      _beamT = -1;
      _beamCooldown = 2;
      _lastFiredLeft = false;
      _rockets.clear();
      _rocketFrameCount = 0;
      _rocketExplosions.clear();
      _isChestAdInProgress = false;
      _isTripleAdInProgress = false;
      _runCoinsAwarded = false;
      _pendingChestCoins = 0;
      _chestPersisted = false;
      _fuelPercent = 1.0;
      _showRefuelOffer = false;
      _refuelOfferShown = false;
      _availableGold = 0.0;
      _showCardSelection = false;
      _offeredCards = [];
      _cards.reset();
      _vfx.clear();
      _shieldRegenAccum = 0.0;
      _luckUltraAccum = 0.0;

      // Boss reset
      _bossPhase = BossPhase.inactive;
      _bossTriggered = false;
      _bossHP = 5000;
      _bossProjectiles.clear();
      _bossClearTimer = 0;
      _bossAttackTimer = 0;
      _dialogueIndex = 0;
      _dialogueTimer?.cancel();
      _dialogueTimer = null;
      _headerVisible = true;


      // Reset any end-sequence flags so things can start normally
      _isEnding = false;
      _engineOff = false;
      _podDead = false;
      _stopStars = false;
      _endSequenceStarted = false;
      _particleSpeed = 1.0;

      _playAgainCount += 1; // Increment play again counter
    });

    if (_playAgainCount >= 3) {
      _adManager.showInterstitialAd(
        onAdClosed: () {
          _setState_(() {
            _playAgainCount = 0;
          });
        },
      );
    }

    if (_playAgainCount >= 3) {
      _adManager.showInterstitialAd(
        onAdClosed: () {
          _setState_(() {
            _playAgainCount = 0;
          });
        },
      );
    }

    // Ensure any existing controllers/timers are stopped before restart
    try {
      _fallingController.stop();
    } catch (_) {}
    try {
      _movementTimer.cancel();
    } catch (_) {}

    // Set preRun true so _startRun() can initialize everything, then start
    _preRun = true;
    await _startRun();
  }

  void _onMenu() {
    // stop ongoing activity and clear runtime-only state before leaving
    _clearGameState();
    Navigator.pushReplacementNamed(context, '/menu');
  }

  void _clearGameState() {
    // Stop tickers/timers and running animations without disposing controllers
    try {
      _reachTicker?.stop();
    } catch (_) {}
    try {
      _movementTimer.cancel();
    } catch (_) {}
    try {
      _fallingController.stop();
    } catch (_) {}
    try {
      _podController?.stop();
    } catch (_) {}

    // Clear in-memory collections and reset runtime counters
    _setState_(() {
      _fallingObjects.clear();
      _bullets.clear();
      _drones.clear();
      _ringBombs.clear();
      _arcs.clear();
      _bombTimer = 0;
      _droneRespawn = 0;
      _ace = null;
      _pickupMotes.clear();
      _aceTimer = 15;
      _beamT = -1;
      _beamCooldown = 2;
      _lastFiredLeft = false;
      _rockets.clear();
      _rocketFrameCount = 0;
      _rocketExplosions.clear();
      _bossPhase = BossPhase.inactive;
      _bossTriggered = false;
      _bossProjectiles.clear();
      _dialogueIndex = 0;
      _dialogueTimer?.cancel();
      _dialogueTimer = null;
      _headerVisible = true;
      _coins = 0;
      _currentReach = 0;
      _currentReachDouble = 0.0;
      _podDead = false;
      _showLevelOver = false;
      _vfx.clear();
    });
  }

  void _onFeedback() {
    FeedbackService.requestReviewOrOpenStore();
  }

  /// Yakıt teklifi sırasında oyunu dondurur ve mevcut altını yükler.
  void _pauseForRefuelOffer() async {
    _reachTicker?.stop();
    try {
      _fallingController.stop();
    } catch (_) {}
    try {
      _movementTimer.cancel();
    } catch (_) {}
    final persistedGold = await StorageService.getSpaceCoins();
    // Oyun içinde toplanan coinleri de bakiyeye ekle
    final multiplier = await StorageService.getGoldMultiplier();
    final inRunGold = _coins.toDouble() * multiplier;
    if (mounted) {
      _setState_(() {
        _showRefuelOffer = true;
        _availableGold = persistedGold + inRunGold;
      });
    }
  }

  /// Yakıt teklifi sonrası oyunu sürdürür.
  void _resumeAfterRefuelOffer() {
    // Ticker elapsed sıfırlanır; yoksa delta negatif olur → yakıt/mesafe bozulur.
    _lastReachElapsed = Duration.zero;
    _reachTicker?.start();
    try {
      _fallingController.repeat();
    } catch (_) {}
    _startPodMovement();
  }

  /// Satın al butonuna basıldığında çalışır.
  Future<void> _handleRefuelBuy() async {
    if (_availableGold < _refuelPrice) {
      return; // yeterli altın yoksa bir şey yapma
    }
    final price = _refuelPrice.toDouble();
    final persistedGold = await StorageService.getSpaceCoins();
    if (!mounted) return;
    final multiplier = await StorageService.getGoldMultiplier();
    final inRunGold = _coins.toDouble() * multiplier;
    // Önce oyun içi coinlerden düş, yetmezse kalıcıdan da düş
    double remaining = price;
    if (inRunGold >= remaining) {
      // Sadece oyun içi coinlerden düş
      final inRunDeduct = remaining / multiplier;
      _setState_(() {
        _coins = (_coins - inRunDeduct).clamp(0, double.infinity).toInt();
      });
      remaining = 0;
    } else {
      // Önce oyun içi coinlerin tamamını kullan
      remaining -= inRunGold;
      _setState_(() {
        _coins = 0;
      });
    }
    // Kalan tutarı kalıcı bakiyeden düş
    final newPersisted = (persistedGold - remaining).clamp(
      0.0,
      double.infinity,
    );
    await CurrencyDataService.saveSpaceCoins(newPersisted);
    if (!mounted) return;
    _setState_(() {
      _fuelPercent = 1.0;
      _availableGold = newPersisted + _coins.toDouble() * multiplier;
      _showRefuelOffer = false;
    });
    _resumeAfterRefuelOffer();
  }

  /// Teklifi reddettiğinde çalışır.
  void _handleRefuelDecline() {
    _setState_(() => _showRefuelOffer = false);
    _resumeAfterRefuelOffer();
  }

  Future<void> _onWatchAd() async {
    if (_isTripleAdInProgress) return; // prevent multiple clicks
    _isTripleAdInProgress = true;
    _setState_(() {});

    // Show rewarded ad; on reward triple the earned coins
    if (kIsWeb) {
      final spawnFood = await _shouldSpawnFood();
      final List<String> foodAssets = [
        'assets/images/level-assets/hamburger.png',
        'assets/images/level-assets/cake.png',
      ];
      final assets = _dangerRocksRemoved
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
      List<String> spawnPool = List.from(assets);
      if (spawnFood) {
        spawnPool.addAll(foodAssets);
        // Burada assetlerin spawn edildiği yerde logu daha net gösteriyoruz
        return;
      }
    }

    _adManager.showRewardedAd(
      onUserEarnedReward: (ad, reward) async {
        final buildContext = context;
        final old = _coins;
        final newTotal = (_coins * 3).clamp(0, 1 << 31);
        final delta = (newTotal - old).toDouble();
        _setState_(() {
          _coins = newTotal;
        });
        // If run coins already persisted at end, persist only the delta now.
        if (_runCoinsAwarded && delta > 0) {
          final multiplier = await CurrencyDataService.getGoldMultiplier();
          await CurrencyDataService.addSpaceCoins(delta * multiplier);
        }
        if (mounted) {
          showDialog<void>(
            context: buildContext,
            builder: (context) => AlertDialog(
              backgroundColor: Colors.grey.shade900,
              title: Text(
                AppLocalizations.of(context)!.reward,
                style: TextStyle(color: Colors.white),
              ),
              content: Text(
                AppLocalizations.of(context)!.reward_applied_message,
                style: const TextStyle(color: Colors.white70),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('OK'),
                ),
              ],
            ),
          );
        }
      },
      onAdClosed: () {},
    );
  }

  Future<void> _onWatchChestAd() async {
    // Watch ad for chest: award a random 300..450 coins
    final rand = Random();
    if (_isChestAdInProgress) return; // prevent multiple clicks
    _isChestAdInProgress = true;
    _setState_(() {});

    if (kIsWeb) {
      final buildContext = context;
      final gained = 300 + rand.nextInt(151); // 300..450
      _setState_(() {
        _pendingChestCoins = gained;
        _chestPersisted = true;
      });
      // Persist chest reward immediately on web fallback
      final multiplier = await StorageService.getGoldMultiplier();
      CurrencyDataService.addSpaceCoins(gained.toDouble() * multiplier);
      if (mounted) {
        showDialog<void>(
          context: buildContext,
          builder: (context) => AlertDialog(
            backgroundColor: Colors.grey.shade900,
            title: Text(
              AppLocalizations.of(context)!.chest_label,
              style: TextStyle(color: Colors.white),
            ),
            content: Text(
              AppLocalizations.of(context)!.earned_coins(gained),
              style: const TextStyle(color: Colors.white70),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
      return;
    }

    _adManager.showRewardedAd(
      onUserEarnedReward: (ad, reward) async {
        final buildContext = context;
        final gained = 300 + rand.nextInt(151); // 300..450
        _setState_(() {
          _pendingChestCoins = gained;
          _chestPersisted = true;
        });
        // Persist chest reward immediately
        final multiplier = await CurrencyDataService.getGoldMultiplier();
        await CurrencyDataService.addSpaceCoins(gained.toDouble() * multiplier);
        if (mounted) {
          showDialog<void>(
            context: buildContext,
            builder: (context) => AlertDialog(
              backgroundColor: Colors.grey.shade900,
              title: Text(
                AppLocalizations.of(context)!.chest_reward,
                style: TextStyle(color: Colors.white),
              ),
              content: Text(
                AppLocalizations.of(context)!.earned_coins(gained),
                style: const TextStyle(color: Colors.white70),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('OK'),
                ),
              ],
            ),
          );
        }
        () {};
      },
    );
  }

  Future<void> _initializeFallingObjects() async {
    final random = Random();
    final foodAssets = [
      'assets/images/level-assets/hamburger.png',
      'assets/images/level-assets/cake.png',
    ];
    final spawnFood = await _shouldSpawnFood();
    final assets = _dangerRocksRemoved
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
    List<String> spawnPool = List.from(assets);
    if (spawnFood) {
      spawnPool.addAll(foodAssets);
    }
    for (int i = 0; i < 5; i++) {
      final asset = spawnPool[random.nextInt(spawnPool.length)];
      final bool isRockAsset =
          asset.endsWith('gray-rock.png') ||
          asset.endsWith('rock.png') ||
          asset.contains('spacestationdamaged') ||
          asset.contains('stationdamaged');
      final int hp = isRockAsset ? _getMaxHitPoints(random) : 1;
      _fallingObjects.add(
        FallingObject(
          assetPath: asset,
          xPosition: _safeRandomX(random),
          yPosition: random.nextDouble() * -1,
          fallSpeed: 0.003,
          hitPoints: hp,
          maxHitPoints: hp,
          rotationSpeed:
              (0.01 + random.nextDouble() * 0.04) *
              (random.nextBool() ? 1 : -1),
        ),
      );
    }
  }

  void _endGame() {
    // kept for backward compatibility: delegate to staged sequence starter
    if (!_endSequenceStarted) _startEndSequence();
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // BOSS FIGHT SYSTEM
  // ═══════════════════════════════════════════════════════════════════════════

  // Pod HP sıfıra inince: pod yok olur, 3sn bekler, sonra oyun biter
  Future<void> _handlePodDeath() async {
    if (_endSequenceStarted) return;
    _destroyShip();
    await Future.delayed(const Duration(seconds: 3));
    if (!mounted) return;
    _startEndSequence();
  }

  Future<void> _startEndSequence() async {
    if (_endSequenceStarted) return;
    _endSequenceStarted = true;

    // Boss aktifse durdur
    _bossPhase = BossPhase.inactive;
    _bossProjectiles.clear();

    // 1) turn off pod engine immediately and stop horizontal movement
    _setState_(() {
      _engineOff = true;
      try {
        _movementTimer.cancel();
      } catch (_) {}
      // stop reach progression immediately
      try {
        _reachTicker?.stop();
      } catch (_) {}
      _reachSpeedPerSec = 0.0;
    });

    // small delay so engine visual disappears first
    await Future.delayed(const Duration(milliseconds: 500));

    // 2) start decelerating falling objects (graceful)
    _setState_(() {
      _isEnding = true;
    });

    // let objects slow for a bit
    await Future.delayed(const Duration(milliseconds: 1400));

    // 3) begin stopping stars
    _setState_(() {
      _stopStars = true;
    });

    // wait until particles slowed (or timeout)
    var waited = 0;
    while (_particleSpeed > 0.02 && waited < 2000) {
      await Future.delayed(const Duration(milliseconds: 100));
      waited += 100;
    }

    // 4) finalize: award coins, show interstitial if needed, then show level over
    if (!mounted) return;

    if (!_runCoinsAwarded) {
      final totalToPersist = _coins.toDouble();
      if (totalToPersist > 0) {
        _runCoinsAwarded = true;
        final multiplier = await StorageService.getGoldMultiplier();
        if (!mounted) return;
        await StorageService.addSpaceCoins(totalToPersist * multiplier);
        if (!mounted) return;
      }
      if (!_chestPersisted) _pendingChestCoins = 0;
      // Skin kartı kazanma mekanizması
      final random = Random();
      final skinChance = random.nextDouble();
      if (skinChance < 0.7) {
        // Oyuncunun sahip olmadığı skinleri bul
        final ownedSkins = await PlayerDataService.getOwnedPodSkins();
        const allCardTypes = ['normal', 'elementary', 'supernova', 'legendary'];

        // Her kart tipi için henüz sahip olunmayan skinleri bul
        final availableByType = <String, List<PodSkin>>{};
        for (final type in allCardTypes) {
          final remaining = podSkinsForCardType(
            type,
          ).where((s) => !ownedSkins.contains(s.id)).toList();
          if (remaining.isNotEmpty) availableByType[type] = remaining;
        }

        // Tüm skinler açıldıysa kart verme
        SkinCard skinCard;
        if (availableByType.isEmpty) {
          final overflowCard = createOverflowRewardCard(
            cardType: allCardTypes[random.nextInt(allCardTypes.length)],
            sourcePrefix: 'run_bonus',
            random: random,
          );
          await StorageService.addSkinCard({
            'id': overflowCard.id,
            'podSkinId': overflowCard.podSkinId,
            'cardType': overflowCard.cardType,
            'rewardType': overflowCard.rewardType,
            'rewardAmount': overflowCard.rewardAmount,
            'isOpened': overflowCard.isOpened,
          });
          debugPrint(
            'Bonus kart kazanildi: ${overflowCard.rewardType} x${overflowCard.rewardAmount}',
          );
        } else if (availableByType.isNotEmpty) {
          // Ağırlıklı kart tipi seçimi: normal=4, elementary=3, supernova=2, legendary=1
          final weightedTypes = <String>[];
          const weights = {
            'normal': 4,
            'elementary': 3,
            'supernova': 2,
            'legendary': 1,
          };
          for (final type in availableByType.keys) {
            for (int i = 0; i < (weights[type] ?? 1); i++) {
              weightedTypes.add(type);
            }
          }
          final cardType = weightedTypes[random.nextInt(weightedTypes.length)];
          final skinPool = availableByType[cardType]!;
          final chosenSkin = skinPool[random.nextInt(skinPool.length)];
          final cardId = 'card_${DateTime.now().millisecondsSinceEpoch}';
          skinCard = SkinCard(
            id: cardId,
            podSkinId: chosenSkin.id,
            cardType: cardType,
          );
          await StorageService.addSkinCard({
            'id': skinCard.id,
            'podSkinId': skinCard.podSkinId,
            'cardType': skinCard.cardType,
            'rewardType': skinCard.rewardType,
            'rewardAmount': skinCard.rewardAmount,
            'isOpened': skinCard.isOpened,
          });
          debugPrint(
            'Skin kartı kazanıldı: ${skinCard.podSkinId}, kart tipi: $cardType',
          );
        } else {
          debugPrint('Tüm skin\'ler açık, kart verilmedi.');
        }
      }
    }

    final adFreeActive = await PreferenceDataService.isadFreeActive();
    if (adFreeActive) {
      await StorageService.saveGamesPlayedSinceLastAd(0);
    } else {
      final stored = await StorageService.getGamesPlayedSinceLastAd();
      final newCount = stored + 1;
      await StorageService.saveGamesPlayedSinceLastAd(newCount);
      final freq = await StorageService.getGamesUntilNextAd();
      if (newCount >= freq) {
        _adManager.showInterstitialAd(
          onAdClosed: () async {
            await StorageService.saveGamesPlayedSinceLastAd(0);
          },
        );
      }
    }

    _vfx.clear();
    _setState_(() {
      _showLevelOver = true;
    });
    // Onboarding için oyun sayıcısını artır
    await StorageService.incrementGamesCompleted();
    // --- En yüksek mesafeyi güncelle ---
    final highestReach = await StorageService.getHighestReach();
    if (_currentReach > highestReach) {
      await StorageService.saveHighestReach(_currentReach.toDouble());
      _setState_(() {
        _taskRefresh++;
      });
    }

    // --- Kümülatif mesafeye ekle + galaktik sektör check ---
    await StorageService.addKumulatifMesafe(_currentReach.toDouble());
    final newSectors = await StorageService.checkAndAwardSectors(
      allSectors.map((s) => s.targetKm).toList(),
    );
    if (newSectors.isNotEmpty && mounted) {
      for (final sectorIndex in newSectors) {
        final sector = allSectors[sectorIndex];
        // Coin ödülü ver
        await StorageService.addSpaceCoins(sector.coinReward);
        if (!mounted) break;
        // Popup göster
        await _showSectorCompletedDialog(sector);
      }
    }
  }

  Future<void> _showSectorCompletedDialog(SectorDefinition sector) async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF062040),
                  Color(0xFF031530),
                  Color(0xFF010A20),
                ],
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: Colors.cyanAccent.withValues(alpha: 0.5),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.cyanAccent.withValues(alpha: 0.2),
                  blurRadius: 40,
                  spreadRadius: 5,
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Üst ikon + rozet
                  Container(
                    width: 70,
                    height: 70,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [Colors.cyan.shade600, Colors.blue.shade800],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.cyanAccent.withValues(alpha: 0.4),
                          blurRadius: 20,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.rocket_launch,
                      color: Colors.white,
                      size: 32,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'SEKTÖR ${sector.index + 1} TAMAMLANDI!',
                    style: const TextStyle(
                      color: Colors.cyanAccent,
                      fontSize: 12,
                      letterSpacing: 2.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    sector.name,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    sector.constellationName,
                    style: TextStyle(
                      color: Colors.cyan.withValues(alpha: 0.6),
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Story fragment
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.cyanAccent.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.cyanAccent.withValues(alpha: 0.15),
                      ),
                    ),
                    child: Text(
                      '"${sector.storyFragment}"',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.cyan.shade100,
                        fontSize: 12,
                        height: 1.5,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Ödül satırı
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.yellow.shade800.withValues(alpha: 0.3),
                          Colors.orange.shade900.withValues(alpha: 0.3),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: Colors.amber.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.monetization_on,
                          color: Colors.amber,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '+${sector.coinReward.toInt()} Coin Kazandın!',
                          style: const TextStyle(
                            color: Colors.amber,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (sector.givesRareSkinCard) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.purple.shade900.withValues(alpha: 0.4),
                            Colors.pink.shade900.withValues(alpha: 0.4),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: Colors.purple.withValues(alpha: 0.4),
                        ),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.auto_awesome,
                            color: Colors.purpleAccent,
                            size: 18,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Nadir Skin Kartı Kazandın!',
                            style: TextStyle(
                              color: Colors.purpleAccent,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.cyanAccent.withValues(
                          alpha: 0.15,
                        ),
                        foregroundColor: Colors.cyanAccent,
                        side: const BorderSide(
                          color: Colors.cyanAccent,
                          width: 1,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: const Text(
                        'DEVAM ET',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          letterSpacing: 2,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
