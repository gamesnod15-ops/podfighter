part of 'game_screen.dart';

extension _GameScreenBossExt on _GameScreenState {
  /// Small hull bar over the ship, shown while the header (with the big
  /// hull bar) is hidden, e.g. during the boss fight.
  Widget _buildMiniPodHPBar() {
    if (_headerVisible || _preRun || _showLevelOver) {
      return const SizedBox.shrink();
    }
    final frac = (_hull / _GameScreenState._hullMax).clamp(0.0, 1.0);
    final color = frac > 0.5
        ? const Color(0xFF3DFF6E)
        : frac > 0.25
        ? const Color(0xFFFFC43B)
        : const Color(0xFFFF3B3B);
    return Container(
      width: 52,
      height: 6,
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white24, width: 0.8),
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: frac,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              color: color,
              boxShadow: [
                BoxShadow(color: color.withValues(alpha: 0.6), blurRadius: 4),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _triggerBossHitFlash() {
    final token = ++_bossHitFlashToken;
    if (mounted) {
      _setState_(() => _bossHitFlashOpacity = 0.92);
    }
    Future.delayed(const Duration(milliseconds: 90), () {
      if (!mounted || token != _bossHitFlashToken) return;
      _setState_(() => _bossHitFlashOpacity = 0.0);
    });
  }

  void _triggerPodHitFlash() {
    final token = ++_podHitFlashToken;
    if (mounted) {
      _setState_(() => _podHitFlashOpacity = 0.95);
    }
    Future.delayed(const Duration(milliseconds: 90), () {
      if (!mounted || token != _podHitFlashToken) return;
      _setState_(() => _podHitFlashOpacity = 0.0);
    });
  }

  void _triggerPreBossCleanup() {
    _setState_(() {
      _currentReachDouble = _currentReach.toDouble();
      _preBossCleanup = true;
      _preBossCleanupTimer = 0.0;
      _bossTriggered = true;
    });
    _explodeAndClearAllObjects();
    _pauseGameForBoss();
    // Boss giriş animasyonu başlatılacak
  }

  // Ekrandaki tüm nesneleri patlat ve temizle
  void _explodeAndClearAllObjects() {
    for (final o in _fallingObjects) {
      if (o.yPosition > -0.1 && o.yPosition < 1.0) {
        _explodeObject(o, scale: 0.9);
      }
    }
    _setState_(() {
      _fallingObjects.clear();
      _bullets.clear();
      _rockets.clear();
      _rocketExplosions.clear();
    });
  }

  // Oyun ilerleyişini ve spawnı durdur
  void _pauseGameForBoss() {
    try {
      _fallingController.stop();
    } catch (_) {}
    // Pod hareketi devam edecek, movementTimer durdurulmaz
    // Ticker zaten temizlik aşamasında return ile donacak
  }

  // ─── Card System Methods ──────────────────────────────────────────────────

  void _updateBoss() {
    if (_bossPhase == BossPhase.inactive) return;
    if (_endSequenceStarted || _showLevelOver || _isEnding) {
      // Oyun bitiyorsa boss'u durdur
      _bossPhase = BossPhase.inactive;
      _bossProjectiles.clear();
      return;
    }

    switch (_bossPhase) {
      case BossPhase.clearing:
        _bossClearTimer++;
        // Ekrandaki tüm objeleri hızla aşağı fırlat (patlama efekti)
        for (var obj in _fallingObjects) {
          obj.fallSpeed = 0.05; // çok hızlı aşağı
        }
        // 60 frame (~1sn) sonra objeleri temizle ve boss'u çıkar
        if (_bossClearTimer >= 60) {
          _fallingObjects.clear();
          _bullets.clear();
          _rockets.clear();
          _rocketExplosions.clear();
          _bossPhase = BossPhase.entering;
          _bossAnimTimer?.cancel();
          _bossFrame = 0;
          _bossAnimTimer = Timer.periodic(const Duration(milliseconds: 80), (
            _,
          ) {
            if (mounted) _setState_(() => _bossFrame = (_bossFrame + 1) % 13);
          });
        }
        break;

      case BossPhase.entering:
        // Boss yukarıdan yavaşça orta ekrana iner (diyalog pozisyonu)
        _bossY += 0.005;
        if (_bossY >= _bossTargetY) {
          _bossY = _bossTargetY;
          _dialogueIndex = 0;
          // Diyalog sırasında animasyonu durdur, tek frame göster
          _bossAnimTimer?.cancel();
          _bossAnimTimer = null;
          _bossFrame = 0;
          _bossPhase = BossPhase.dialogue;
        }
        break;

      case BossPhase.dialogue:
        // Diyalog zamanlayıcısı yok ise bir sonraki diyaloğu başlat
        if (_dialogueTimer == null && _dialogueIndex < _bossDialogues.length) {
          _dialogueTimer = Timer(_GameScreenState._dialogueDuration, () {
            if (!mounted) return;
            _dialogueTimer = null;
            _setState_(() {
              _dialogueIndex++;
              if (_dialogueIndex >= _bossDialogues.length) {
                // Tüm diyaloglar bitti → saldırı konumuna geç
                _bossPhase = BossPhase.fightEntry;
              }
            });
          });
        }
        break;

      case BossPhase.fightEntry:
        // Boss diyalog konumundan savaş konumuna (üste) hızlıca çıkar
        _bossY -= 0.010;
        if (_bossY <= _bossBaseY) {
          _bossY = _bossBaseY;
          _bossPhase = BossPhase.fighting;
          _bossAttackTimer = 0;
          _bossHP = _bossMaxHP; // Boss savaşına girerken HP sıfırla (5000)
          _setState_(() {});
          // Savaş animasyonu normalden yavaş (120ms, giriş 80ms yerine)
          _bossAnimTimer?.cancel();
          _bossAnimTimer = Timer.periodic(const Duration(milliseconds: 120), (
            _,
          ) {
            if (mounted) _setState_(() => _bossFrame = (_bossFrame + 1) % 13);
          });
        }
        break;

      case BossPhase.fighting:
        // Sway hareketi (daha büyük ve hızlı)
        _bossSwayAngle += 0.035; // Daha hızlı salınım
        _bossX = _bossBaseX + sin(_bossSwayAngle) * 0.22; // Daha geniş salınım
        _bossY =
            _bossBaseY +
            sin(_bossSwayAngle * 1.7) * 0.06; // Daha geniş dikey salınım

        // Saldırı zamanlayıcı
        _bossX = _bossBaseX + sin(_bossSwayAngle) * 0.18;
        _bossY = _bossBaseY + sin(_bossSwayAngle * 1.7) * 0.025;
        _bossAttackTimer++;

        // Saldırı yoğunluğu boss HP'ye göre artar
        // Faz 1: HP>3000, Faz 2: HP>1000, Faz 3: HP<=1000
        final int bombInterval = _bossHP > 3000
            ? 90
            : (_bossHP > 1000 ? 60 : 40);
        final int missileInterval = _bossHP > 3000
            ? 120
            : (_bossHP > 1000 ? 80 : 55);
        final int missileOffset = _bossHP > 3000
            ? 45
            : (_bossHP > 1000 ? 30 : 20);
        final int spreadInterval = _bossHP > 3000
            ? 200
            : (_bossHP > 1000 ? 140 : 90);
        final int spreadOffset = _bossHP > 3000
            ? 100
            : (_bossHP > 1000 ? 70 : 45);
        final double missileDy = _bossHP > 3000
            ? 0.007
            : (_bossHP > 1000 ? 0.009 : 0.012);
        final double bombDy = _bossHP > 3000
            ? 0.006
            : (_bossHP > 1000 ? 0.008 : 0.010);
        // Faz 3'te 5'li, diğerlerinde 3'lü yayılım
        final int spreadCount = _bossHP > 1000 ? 3 : 5;

        // Bomba
        if (_bossAttackTimer % bombInterval == 0) {
          _shakeScreen(2.0);
          _bossProjectiles.add(
            BossProjectile(
              x: _bossX + 0.02,
              y: _bossY + 0.15,
              dx: 0.0,
              dy: bombDy,
              type: 'bomb',
            ),
          );
          // Faz 3'te çift bomba (son can)
          if (_bossHP <= 1000) {
            _bossProjectiles.add(
              BossProjectile(
                x: _bossX - 0.04,
                y: _bossY + 0.15,
                dx: 0.0,
                dy: bombDy,
                type: 'bomb',
              ),
            );
          }
        }

        // Hedefli mermi (pod'a doğru)
        if (_bossAttackTimer % missileInterval == missileOffset) {
          final dirX = (_podPositionX - _bossX) * 0.008;
          _bossProjectiles.add(
            BossProjectile(
              x: _bossX,
              y: _bossY + 0.15,
              dx: dirX.clamp(-0.006, 0.006),
              dy: missileDy,
              type: 'missile',
            ),
          );
          // Faz 2 ve 3'te ikinci hedefli mermi biraz gecikmeli
          if (_bossHP <= 3000) {
            _bossProjectiles.add(
              BossProjectile(
                x: _bossX + 0.05,
                y: _bossY + 0.15,
                dx: dirX.clamp(-0.006, 0.006),
                dy: missileDy * 0.85,
                type: 'missile',
              ),
            );
          }
        }

        // Yayılım saldırısı (laser)
        if (_bossAttackTimer % spreadInterval == spreadOffset) {
          final int half = spreadCount ~/ 2;
          for (int i = -half; i <= half; i++) {
            _bossProjectiles.add(
              BossProjectile(
                x: _bossX,
                y: _bossY + 0.15,
                dx: i * 0.004,
                dy: _bossHP > 1000 ? 0.005 : 0.007,
                type: 'laser',
              ),
            );
          }
        }

        // Boss mermilerini güncelle
        _updateBossProjectiles();

        // Boss'a isabet eden oyuncu mermileri
        _checkBulletsBossCollision();

        // Boss öldü mü?
        if (_bossHP <= 0) {
          _bossPhase = BossPhase.dying;
          _bossAnimTimer?.cancel();
          _bossAnimTimer = null;
          _bossClearTimer = 0;
          _bossProjectiles.clear();
          // Bonus coin
          _coins += 500;
          _showFloatingText(_bossX, _bossY + 0.1, '+500 🪙');
        }
        break;

      case BossPhase.dying:
        _bossClearTimer++;
        // 30 frame (~0.5sn) sonra boss kaybolur, oyun devam eder
        if (_bossClearTimer >= 30) {
          _bossPhase = BossPhase.inactive;
          // Yeni objeler oluştur ve oyun devam etsin
          _bossY = -0.4;
          _bossX = _bossBaseX;
          _bossSwayAngle = 0.0;
          _bossProjectiles.clear();
          _bossClearTimer = 0;
          _headerVisible = true; // Header'ı geri göster
          _initializeFallingObjects();
        }
        break;

      case BossPhase.inactive:
        break;
    }
    _setState_(() {});
  }

  void _updateBossProjectiles() {
    final toRemove = <BossProjectile>[];
    bool podWasHit = false;

    for (final proj in _bossProjectiles) {
      // Boss shots travel at 60% of their launch speed so they can be
      // dodged.
      proj.x += proj.dx * 0.6;
      proj.y += proj.dy * 0.6;

      // Ekran dışına çıktıysa sil
      if (proj.y > 1.1 || proj.x < -0.1 || proj.x > 1.1) {
        toRemove.add(proj);
        continue;
      }

      // Pod / kalkan ile çarpışma kontrolü
      final projPx = Offset(
        _screenSize.width * proj.x,
        _screenSize.height * proj.y,
      );
      final bool shieldUp = _shieldController?.isAvailable ?? false;
      final bool touching = shieldUp
          ? (projPx - _podCenter()).distance < _shieldRadius
          : (projPx - _podCenter()).distance < _shipWidth * 0.45 + 10;

      if (touching) {
        toRemove.add(proj);
        podWasHit = true;
        // Kalkan varsa hasarı kalkan canından düş, yoksa gövde canından.
        final double shieldDmg = proj.type == 'bomb'
            ? 34
            : proj.type == 'missile'
            ? 25
            : 15;
        final double hullDmg = proj.type == 'bomb'
            ? 20
            : proj.type == 'missile'
            ? 15
            : 10;
        if (!_shieldTakeHit(shieldDmg, projPx) &&
            !_hullHit(hullDmg, projPx) &&
            !_endSequenceStarted) {
          _handlePodDeath();
        }
      }
    }

    _bossProjectiles.removeWhere((p) => toRemove.contains(p));
    if (podWasHit) {
      _triggerPodHitFlash();
    }
  }

  void _checkBulletsBossCollision() {
    final bulletsToRemove = <Bullet>[];
    final screenW = MediaQuery.of(context).size.width;
    final screenH = MediaQuery.of(context).size.height;
    bool bossWasHit = false;

    // Trimlenmiş sprite direkt _bossWidth x _bossHeight olarak render ediliyor.
    // HP bar: 8px yükseklik + 4px marginBottom = 12px (yalnızca fighting fazında)
    final double hpBarH = (_bossPhase == BossPhase.fighting) ? 12.0 : 0.0;
    final double bossLeft = _bossX * screenW - _GameScreenState._bossWidth / 2;
    final double bossTop = _bossY * screenH + hpBarH;
    final double bossRight = bossLeft + _GameScreenState._bossWidth;
    final double bossBottom = bossTop + _GameScreenState._bossHeight;

    for (final bullet in _bullets) {
      final double bulletX = bullet.xPosition * screenW;
      final double bulletY = bullet.yPosition * screenH;
      if (bulletX >= bossLeft &&
          bulletX <= bossRight &&
          bulletY >= bossTop &&
          bulletY <= bossBottom) {
        bulletsToRemove.add(bullet);
        bossWasHit = true;
        _vfx.hit(Offset(bulletX, bulletY), _bulletColor(bullet.type));
        _vfx.explosion(Offset(bulletX, bulletY), scale: 0.35);
        _bossHP = max(0, _bossHP - bullet.damage);
        if (bullet.type == 'chain') {
          _chainZap(Offset(bulletX, bulletY), bullet.damage, null);
        }
        // Mermi boss'a isabet hasarını göster
        _showFloatingText(
          bulletX,
          bulletY,
          '-${bullet.damage}',
          isCrit: bullet.isCrit,
        );
      }
    }
    _bullets.removeWhere((b) => bulletsToRemove.contains(b));
    if (bossWasHit) {
      _triggerBossHitFlash();
      _shakeScreen(3.0);
    }
  }
}

enum BossPhase {
  inactive,
  clearing,
  entering,
  dialogue,
  fightEntry,
  fighting,
  dying,
}

// FloatingText modeli models/floating_text.dart'a taşındı.
