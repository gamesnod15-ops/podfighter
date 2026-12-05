import 'dart:async';
import 'dart:math';
import 'package:pod_fighter/l10n/app_localizations.dart';
import 'package:pod_fighter/models/sector_model.dart';
import 'package:pod_fighter/models/skin_models.dart';
import 'package:pod_fighter/services/data/storage/player_data_service.dart';
import 'package:pod_fighter/services/monetization/ad_helper.dart';
import 'package:pod_fighter/services/platform/feedback_service.dart';
import 'package:pod_fighter/services/storage_service.dart';
import 'package:pod_fighter/services/data/storage/currency_data_service.dart';
import 'package:pod_fighter/services/data/storage/progress_data_service.dart';
import 'package:pod_fighter/services/data/storage/upgrade_data_service.dart';
import 'package:pod_fighter/services/data/storage/lives_data_service.dart';
import 'package:pod_fighter/services/data/storage/preference_data_service.dart';
import 'package:pod_fighter/services/data/storage/score_data_service.dart';
import 'package:pod_fighter/game_systems/enemy_formation_system.dart';
import 'package:pod_fighter/entities/enemies/formation_enemy.dart';
import 'package:pod_fighter/widgets/game/enemy_formation_layer.dart';
import 'package:pod_fighter/widgets/effects/background/space_background.dart';
import 'package:pod_fighter/widgets/effects/vfx/vfx_system.dart';
import 'package:pod_fighter/widgets/effects/vfx/vfx_textures.dart';
import 'package:pod_fighter/widgets/hud/ui/level_header.dart';
import 'package:pod_fighter/widgets/dialogs/level_over.dart';
import 'package:pod_fighter/models/game_models.dart';
import 'package:pod_fighter/models/bullet.dart';
import 'package:pod_fighter/models/rocket.dart';
import 'package:pod_fighter/models/rocket_explosion.dart';
import 'package:pod_fighter/models/boss_projectile.dart';
import 'package:pod_fighter/models/falling_object.dart';
import 'package:pod_fighter/widgets/tutorial/level_tutorial.dart';
import 'package:pod_fighter/widgets/skin_widget/shield_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:pod_fighter/widgets/hud/ui/pod_widget.dart';
import 'package:pod_fighter/services/audio_service.dart';
import 'package:pod_fighter/services/game_settings.dart';
import 'package:pod_fighter/services/platform/haptic_service.dart';
import 'package:pod_fighter/widgets/common/shiny_blue_container.dart';
import 'package:pod_fighter/widgets/hud/ui/tasks_widget.dart';
import 'package:pod_fighter/widgets/dialogs/no_danger_rock_ad.dart';
import 'package:flutter/scheduler.dart';
import 'package:pod_fighter/widgets/effects/effects_api.dart';
import 'package:pod_fighter/widgets/hud/ui/fuel_bar.dart';
import 'package:pod_fighter/models/power_card_definitions.dart';
import 'package:pod_fighter/widgets/dialogs/card_selection_overlay.dart';
import 'package:pod_fighter/models/floating_text.dart';

part 'game_screen_boss.dart';
part 'game_screen_card_system.dart';
part 'game_screen_game_loop.dart';
part 'game_screen_lifecycle.dart';
part 'game_screen_extensions.dart';
part 'game_screen_vfx.dart';
part 'game_screen_weapons.dart';
part 'game_screen_specials.dart';
part 'game_screen_ace.dart';
part 'game_screen_pickup.dart';
part 'game_screen_hull.dart';

class GameScreen extends StatefulWidget {
  final DistanceGoalSystem? goalSystem;

  const GameScreen({super.key, this.goalSystem});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with TickerProviderStateMixin {
  double _preBossCleanupTimer = 0.0;
  bool _preBossCleanup = false;

  int _lastQuestReach = 0;
  late double _podPositionX = 0.5; // Start in the middle
  late double _targetPodX = 0.5; // Target X for smooth movement (0..1)
  late double _podRoll = 0.0; // pod tilt roll for left/right movement
  late double _targetTilt = 0.0; // 🎯 hedef eğim
  late Timer _movementTimer;
  AnimationController? _podController;
  late int
  _reach; // Starting reach value (will be initialized from goalSystem or default)
  late AnimationController _fallingController;
  ShieldController? _shieldController;

  bool _isEnding = false;
  double _enginePower = 1.0; // 0..1, smoothed engine flame strength
  bool _engineOff = false; // pod engine off immediately at sequence start
  bool _podDead = false; // pod HP sıfıra indi, pod görsel olarak gizlenir
  String? _activeSkinAsset; // Aktif pod skin asset yolu
  String? _activeSkinId; // Aktif pod skin id (damage çarpanı için)
  bool _stopStars = false; // start stopping stars after objects slowed
  bool _endSequenceStarted = false; // guard to avoid re-entry
  bool _preRun = true; // show pre-run modal until user starts or watches ad
  bool _dangerRocksRemoved = false; // set when ad reward granted
  bool _showLevelOver = false;

  // === WEAPON SYSTEM ===
  int _weaponLevel = 0; // loaded from storage; >= 1 means pod shoots
  final List<Bullet> _bullets = [];
  int _lastFireFrame = -100000; // ms on [_fireClock] of the last volley
  final Stopwatch _fireClock = Stopwatch()..start();
  int _holdDir = 0; // held on-screen move arrow: -1 left, 1 right, 0 none
  bool _firing = false; // fire button held

  // Hull health: the ship survives several hits; green heal pickups
  // dropped by destroyed enemies and rocks restore it.
  static const double _hullMax = 100;
  // Distance (px) from the screen bottom to the bottom of the ship box;
  // keeps the ship just above the control buttons.
  static const double _podBottom = 64;
  double _hull = _hullMax;
  double _hullHitTime = -10; // vfx time of the last hull hit
  final List<_HealPickup> _heals = [];

  // Energy shield visuals
  double _shieldHitTime = -10; // vfx time of the last shield hit
  Offset _shieldHitAt = Offset.zero; // hit direction relative to the ship
  double _shieldUpTime = -10; // vfx time the shield was last raised
  bool _shieldWasUp = false;

  // Pickup effect (diamonds, crates, fuel)
  double _pickupTime = -10;
  Color _pickupColor = const Color(0xFFFFE27A);
  bool _pickupBig = false;
  final List<_PickupMote> _pickupMotes = [];

  // Run start: the ship flies in from below the screen
  double _introStart = -100; // vfx time the fly-in started
  static const double _introDuration = 1.3; // seconds

  // Special weapons (weapon upgrade card) and guard drones
  final List<_LightningArc> _arcs = [];
  final List<_RingBomb> _ringBombs = [];
  double _bombTimer = 0;
  int _lastChainMs = -100000;
  final List<_GuardDrone> _drones = [];
  double _droneRespawn = 0;

  // Fleeing ace ship and the flame laser
  _AceShip? _ace;
  double _aceTimer = 15; // seconds until the next ace ship
  double _beamT = -1; // flame laser sweep time (-1 = off)
  double _beamCooldown = 2;
  final Map<Object, double> _beamBurn = {}; // next burn tick per target
  bool _lastFiredLeft = false; // hangi namlu son ates etti

  // === ROCKET LAUNCHER ===
  int _rocketLevel = 0;
  int _rocketFrameCount = 0; // frame counter for 20s interval
  final List<Rocket> _rockets = [];
  final List<RocketExplosion> _rocketExplosions = [];

  bool _isChestAdInProgress = false;
  bool _isTripleAdInProgress = false;
  bool _runCoinsAwarded = false;
  bool _chestPersisted = false; // free shield for the run
  bool _showLevelTutorial = false; // show level-specific tutorial once

  int _playAgainCount = 0; // Play again button counter

  double _podPositionY = 0.9; // Start near the bottom
  double _particleSpeed = 1.0;
  double _currentReachDouble = 0.0;
  double _reachDurationSeconds = 8.0;
  double _reachSpeedPerSec = 0.0;
  double _fuelPercent = 1.0; // Fuel bar reset
  bool _showRefuelOffer = false;
  bool _taskModalOpen = false;
  bool _refuelOfferShown = false;
  double _availableGold = 0.0;

  int _coins = 0; // Coins counter
  int _currentReach = 0; // Tracks the current progress
  // Ticker-based reach updater for smooth, frame-rate independent progress
  Ticker? _reachTicker;
  Duration _lastReachElapsed = Duration.zero;

  final List<FallingObject> _fallingObjects = [];
  final AdManager _adManager = AdManager();
  final List<FloatingText> _floatingTexts = [];

  // ─── ENEMY FORMATION SYSTEM ─────────────────────────────────────────────
  EnemyFormationSystem? _enemyFormation;
  double _formationSpawnTimer = 0.0; // son spawn'dan bu yana geçen süre (s)
  double _nextFormationDelay = 12.0; // ilk formasyon için bekleme süresi (s)
  final GlobalKey _coinTargetKey = GlobalKey();

  int _pendingChestCoins = 0;
  int _taskRefresh = 0;
  int _extraRockFrameCount = 0; // throttle extra meteor spawning
  int _speedUpgradeLevel = 0; // HIZ upgrade level loaded from storage
  int _nextUniqueId = 0; // monotonically incrementing ID for widget keys

  // ─── BOSS SYSTEM ───────────────────────────────────────────────────────
  BossPhase _bossPhase = BossPhase.inactive;
  bool _bossTriggered = false; // prevent re-trigger after boss beaten
  int _bossFrame = 0;
  Timer? _bossAnimTimer;
  double _bossX = 0.5; // normalized X (0..1)
  double _bossY = -0.4; // normalized Y, starts above screen
  int _bossHP = 5000;
  final int _bossMaxHP = 5000;
  double _bossSwayAngle = 0.0; // oscillation angle
  int _bossAttackTimer = 0; // frame counter for attacks
  int _bossClearTimer = 0; // frame counter for clearing phase
  final List<BossProjectile> _bossProjectiles = [];
  final double _bossBaseX = 0.5; // sway center
  final double _bossBaseY = 0.045; // original top fight position
  // _bossTargetY (center) used for intro only
  // Trimlenmiş sprite boyutu: 448x268 → ekranda 296x178 render edilir
  static const double _bossWidth = 296.0;
  static const double _bossHeight = 178.0;
  double _bossHitFlashOpacity = 0.0;
  double _podHitFlashOpacity = 0.0;
  int _bossHitFlashToken = 0;
  int _podHitFlashToken = 0;

  // ─── BOSS INTRO SEQUENCE ─────────────────────────────────────────────────
  bool _headerVisible = true;
  final double _bossTargetY = 0.30; // Mid-screen for dialogue phase
  final List<String> _bossDialogues = const [
    'Yeterince ilerlediğini mi sandın?',
    'Bu yolculuğun sonu burada!',
    'HAZIR OL!',
  ];
  int _dialogueIndex = 0;
  Timer? _dialogueTimer;
  static const Duration _dialogueDuration = Duration(seconds: 2);

  // ─── Power Card System ───────────────────────────────────────────────────
  final CardRunState _cards = CardRunState();
  bool _showCardSelection = false;
  List<PowerCardDef> _offeredCards = [];
  static const int _cardMilestoneInterval = 80; // her 80km'de bir kart
  double _shieldRegenAccum = 0.0; // shield regen timer (saniye)
  double _luckUltraAccum = 0.0; // luck field ULTRA fuel timer (saniye)
  int get _refuelPrice => 100 + _speedUpgradeLevel * 50;

  // ─── VISUAL EFFECTS (particles, glow, explosions) ──────────────────────
  final VfxSystem _vfx = VfxSystem();
  Ticker? _vfxTicker;
  Duration _vfxLastTick = Duration.zero;
  Size _screenSize = Size.zero;

  // ─── SCREEN SHAKE ────────────────────────────────────────────────────────
  double _shakeIntensity = 0.0;
  final double _shakeDecay = 0.88;
  Offset _shakeOffset = Offset.zero;

  void _shakeScreen(double intensity) {
    if (!GameSettings.instance.screenShake) return;
    _shakeIntensity = intensity.clamp(0.0, 20.0);
  }
  //.............................................................//

  bool get _isBossEncounterActive =>
      _preBossCleanup || _bossPhase != BossPhase.inactive;

  @override
  void initState() {
    super.initState();
    _initVfx();
    _initAsync();
    // Her zaman güncel mesafe hedefini kullan
  }

  @override
  void dispose() {
    _podController?.dispose();
    _fallingController.removeListener(_updateFallingObjects);
    _fallingController.dispose();
    _movementTimer.cancel(); // Timer'ı iptal et
    _bossAnimTimer?.cancel();
    _dialogueTimer?.cancel();
    _reachTicker?.dispose();
    _vfxTicker?.dispose();
    _vfx.dispose();
    _adManager.dispose();
    try {
      _shieldController?.dispose();
    } catch (_) {}
    super.dispose();
    // Event sistemini sıfırla (opsiyonel)
  }

  void _startPodMovement() {
    // Update rate follows the FPS limit setting (30 / 60 / 120). All
    // per-step factors are scaled so the feel is the same at any rate.
    final settings = GameSettings.instance;
    final stepMs = (1000 / settings.fpsLimit).round();
    final steps = stepMs / 16.667;
    _movementTimer = Timer.periodic(Duration(milliseconds: stepMs), (timer) {
      if (mounted) {
        _applyHeldArrow();
        if (_firing &&
            (_showCardSelection || _showLevelOver || _podDead || _preRun)) {
          _firing = false; // fire button is hidden: release it
        }
        if (_firing) _tryFire();
        setState(() {
          _podPositionY -= 0.01 * steps; // Move upward gradually
          if (_podPositionY < -0.1) {
            _podPositionY = 0.9; // Reset to bottom if it goes off-screen
          }

          // Smoothly interpolate toward target X; the Hareket Hassasiyeti
          // setting decides how quickly the pod follows the finger.
          final follow = 0.08 + 0.2 * settings.sensitivity;
          final dx = _targetPodX - _podPositionX;
          _podPositionX += dx * (1 - pow(1 - follow, steps));
          // Keep the whole ship (and its shield) on screen.
          if (_screenSize.width > 0) {
            final w = _screenSize.width;
            final half = _shipWidth * 0.62;
            final minX = ((half - 12) / w).clamp(0.0, 0.5);
            final maxX = ((w - half - 12) / w).clamp(0.5, 1.0);
            _podPositionX = _podPositionX.clamp(minX, maxX);
          } else {
            _podPositionX = _podPositionX.clamp(0.05, 0.95);
          }

          // 🎯 yumuşak eğim (lerp)
          double currentZ = _podRoll;
          double newZ =
              currentZ + (_targetTilt - currentZ) * (1 - pow(0.9, steps));
          _podRoll = newZ.clamp(-0.5, 0.5);

          // 🧘 bırakınca düzleşsin
          _targetTilt *= pow(0.9, steps);

          // Screen shake decay
          if (_shakeIntensity > 0.1) {
            _shakeIntensity *= pow(_shakeDecay, steps);
            _shakeOffset = Offset(
              (Random().nextDouble() - 0.5) * _shakeIntensity,
              (Random().nextDouble() - 0.5) * _shakeIntensity,
            );
          } else {
            _shakeIntensity = 0.0;
            _shakeOffset = Offset.zero;
          }

          // Pod engine exhaust (blue plasma puffs)
          if (!_engineOff && !_podDead && !_preRun && _enginePower > 0.5) {
            if (_usesWarship) {
              for (final n in _warshipNozzles()) {
                _vfx.thruster(n.pos, const Color(0xFF3DB8FF),
                    strength: n.main ? 1.0 : 0.7);
              }
            } else {
              final nozzle = _podNozzle();
              _vfx.thruster(nozzle, const Color(0xFF3D9BFF));
              _vfx.thruster(nozzle, const Color(0xFF7FC4FF), strength: 0.8);
            }
          }
        });
      }
    });
  }

  void _setState_(VoidCallback fn) => setState(fn);

  @override
  Widget build(BuildContext context) {
    if (_shieldController == null) {
      return const SizedBox.shrink();
    }

    final screenSize = MediaQuery.of(context).size;
    _screenSize = screenSize;
    final screenW = screenSize.width;
    final screenH = screenSize.height;

    return Transform.translate(
      offset: _shakeOffset,
      child: Scaffold(
        body: GestureDetector(
          // Movement and firing use the on-screen buttons only.
          child: Stack(
            children: [
              Positioned.fill(
                child: SpaceBackground(
                  cameraX: _podPositionX,
                  active: !_preRun,
                  speed: _particleSpeed,
                ),
              ),
              // Cinematic vignette over the background only, so the pod, enemies
              // and effects stay at full brightness
              const Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        radius: 1.05,
                        colors: [Color(0x00000000), Color(0x8C01030C)],
                        stops: [0.55, 1.0],
                      ),
                    ),
                  ),
                ),
              ),
              // Glow below sprites: engine flames, collectible halos
              Positioned.fill(
                child: IgnorePointer(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: VfxPainter(_vfx, under: true),
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: _GameScreenState._podBottom - _introLift, // flies in from below at run start
                left: screenW * _podPositionX - 20,
                child: _podDead
                    ? const SizedBox(width: 64, height: 128)
                    : ValueListenableBuilder<bool>(
                        valueListenable: _shieldController!.available,
                        builder: (context, available, child) {
                          return SizedBox(
                            width: 64,
                            height: 128,
                            child: Stack(
                              clipBehavior: Clip.none,
                              alignment: Alignment.center,
                              children: [
                                Positioned(
                                  top: 22,
                                  child: _buildMiniPodHPBar(),
                                ),
                                // Scaled to the screen width so the ship
                                // is not too big on narrow phones; blinks
                                // for a moment after a hull hit.
                                Opacity(
                                  opacity: _hullBlinkOpacity,
                                  child: Transform.scale(
                                    scale: _shipScale,
                                    child: PodWidget(
                                      positionX: _podPositionX,
                                      roll: _podRoll,
                                      engineOn: !_engineOff,
                                      shieldAsset: 'assets/images/pod-shield.png',
                                      // The shield is drawn as a live energy
                                      // barrier in the VFX layer instead.
                                      shieldVisible: false,
                                      shieldScale: 1.08,
                                      shieldOpacity: 0.9,
                                      skinAsset: _activeSkinAsset,
                                      warship: _activeSkinAsset == null,
                                    ),
                                  ),
                                ),
                                IgnorePointer(
                                  child: AnimatedOpacity(
                                    duration: const Duration(milliseconds: 110),
                                    opacity: _podHitFlashOpacity,
                                    child: Container(
                                      width: 70 * _shipScale,
                                      height: 70 * _shipScale,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        gradient: RadialGradient(
                                          colors: [
                                            Colors.white.withValues(
                                              alpha: 0.92,
                                            ),
                                            const Color(
                                              0xFF9AF4FF,
                                            ).withValues(alpha: 0.48),
                                            Colors.transparent,
                                          ],
                                          stops: const [0.0, 0.36, 1.0],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
              ..._fallingObjects.map((object) {
                return Positioned(
                  top: screenH * object.yPosition,
                  left: screenW * object.xPosition,
                  child: Transform.rotate(
                    angle: object.rotation,
                    child: SizedBox(
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          if (object.assetPath == 'fuel_tank')
                            Image.asset(
                              'assets/images/level-assets/fuel-box.png',
                              width: 45,
                              height: 45,
                            )
                          else
                            Image.asset(
                              object.assetPath,
                              width:
                                  object.assetPath ==
                                      'assets/images/level-assets/spacestationdamaged.png'
                                  ? 90
                                  : object.assetPath ==
                                        'assets/images/level-assets/station.png'
                                  ? 90
                                  : object.assetPath.endsWith('rock.png') ||
                                        object.assetPath.endsWith(
                                          'gray-rock.png',
                                        )
                                  ? 50
                                  : 44,
                            ),
                          if (object.maxHitPoints > 1)
                            Text(
                              '${object.hitPoints}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                                shadows: [
                                  Shadow(
                                    color: Colors.black,
                                    blurRadius: 4,
                                    offset: Offset(0, 1),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
              // Green heal pickups (restore hull health).
              ..._buildHealPickups(),
              // Bullets are drawn by the VFX layer (glowing plasma bolts).
              // === ROCKETS ===
              ..._rockets.map((rocket) {
                return Positioned(
                  top: screenH * rocket.yPosition - 25,
                  left: screenW * rocket.xPosition - 15,
                  child: Transform.rotate(
                    angle: rocket.angle,
                    child: Image.asset(
                      'assets/images/level-assets/missile.png',
                      width: 30,
                      height: 50,
                    ),
                  ),
                );
              }),
              // floating texts removed from here — moved after boss block
              // === BOSS ===
              if (_bossPhase != BossPhase.inactive) ...[
                // Boss GIF
                if (_bossPhase != BossPhase.clearing)
                  Positioned(
                    top: screenH * _bossY,
                    left: screenW * _bossX - _bossWidth / 2,
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 200),
                      opacity: _bossPhase == BossPhase.dying
                          ? (1.0 - (_bossClearTimer / 30.0)).clamp(0.0, 1.0)
                          : 1.0,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // Diyalog balonu (giriş sırası sırasında)
                          if (_bossPhase == BossPhase.dialogue &&
                              _dialogueIndex < _bossDialogues.length)
                            Container(
                              constraints: const BoxConstraints(maxWidth: 240),
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(
                                  0xFF1A0A2E,
                                ).withValues(alpha: 0.92),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: Colors.redAccent.withValues(
                                    alpha: 0.8,
                                  ),
                                  width: 1.5,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.red.withValues(alpha: 0.4),
                                    blurRadius: 12,
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),
                              child: Text(
                                _bossDialogues[_dialogueIndex],
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  height: 1.3,
                                ),
                              ),
                            ),
                          // HP Bar – tek bar, rengi aktif can segmentine göre değişir
                          if (_bossPhase == BossPhase.fighting)
                            Builder(
                              builder: (_) {
                                // Aktif segment rengini belirle
                                final Color barColor = _bossHP > 4000
                                    ? const Color(0xFF00E5FF) // cyan
                                    : _bossHP > 3000
                                    ? const Color(0xFF69F0AE) // yeşil
                                    : _bossHP > 2000
                                    ? const Color(0xFFFFD740) // sarı
                                    : _bossHP > 1000
                                    ? const Color(0xFFFF6D00) // turuncu
                                    : const Color(0xFFFF1744); // kırmızı
                                final double fill = (_bossHP / _bossMaxHP)
                                    .clamp(0.0, 1.0);
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 4),
                                  width: _bossWidth,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(4),
                                    color: Colors.black45,
                                    border: Border.all(
                                      color: Colors.white24,
                                      width: 0.8,
                                    ),
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(3),
                                    child: Align(
                                      alignment: Alignment.centerLeft,
                                      child: FractionallySizedBox(
                                        widthFactor: fill,
                                        child: Container(
                                          decoration: BoxDecoration(
                                            color: barColor,
                                            boxShadow: [
                                              BoxShadow(
                                                color: barColor.withValues(
                                                  alpha: 0.6,
                                                ),
                                                blurRadius: 6,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          // Boss sprite – trimlenmiş PNG, OverflowBox/Scale gerek yok
                          Stack(
                            alignment: Alignment.center,
                            children: [
                              SizedBox(
                                width: _bossWidth,
                                height: _bossHeight,
                                child: Image.asset(
                                  'assets/images/level-assets/bosses/boss-level-1/sp-${_bossFrame + 1}.png',
                                  fit: BoxFit.contain,
                                ),
                              ),
                              IgnorePointer(
                                child: AnimatedOpacity(
                                  duration: const Duration(milliseconds: 110),
                                  opacity: _bossHitFlashOpacity,
                                  child: Container(
                                    width: _bossWidth,
                                    height: _bossHeight,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(12),
                                      gradient: RadialGradient(
                                        colors: [
                                          Colors.white.withValues(alpha: 0.96),
                                          const Color(
                                            0xFFFFE9A8,
                                          ).withValues(alpha: 0.54),
                                          Colors.transparent,
                                        ],
                                        stops: const [0.0, 0.3, 1.0],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                // Boss mermileri
                // (laser bolts are drawn by the VFX layer)
                ..._bossProjectiles.where((p) => p.type != 'laser').map((
                  proj,
                ) {
                  Gradient grad;
                  double projW, projH;
                  List<BoxShadow> projShadows;
                  BorderRadius br;
                  switch (proj.type) {
                    case 'bomb':
                      projW = 18;
                      projH = 18;
                      br = BorderRadius.circular(9);
                      grad = const RadialGradient(
                        center: Alignment(0.0, -0.3),
                        colors: [
                          Color(0xFFFFDD44),
                          Color(0xFFFF6600),
                          Color(0xFFCC2200),
                        ],
                        stops: [0.0, 0.5, 1.0],
                      );
                      projShadows = [
                        BoxShadow(
                          color: Color(0xFFFF6600),
                          blurRadius: 16,
                          spreadRadius: 4,
                        ),
                        BoxShadow(
                          color: Color(0x99FF4400),
                          blurRadius: 30,
                          spreadRadius: 8,
                        ),
                      ];
                      break;
                    case 'missile':
                      projW = 8;
                      projH = 24;
                      br = BorderRadius.circular(4);
                      grad = const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0xFFFF6666),
                          Color(0xFFFF1100),
                          Color(0xFF990000),
                          Color(0x00990000),
                        ],
                        stops: [0.0, 0.5, 0.8, 1.0],
                      );
                      projShadows = [
                        BoxShadow(
                          color: Color(0xFFFF3333),
                          blurRadius: 10,
                          spreadRadius: 2,
                        ),
                        BoxShadow(
                          color: Color(0x77FF0000),
                          blurRadius: 24,
                          spreadRadius: 6,
                        ),
                      ];
                      break;
                    case 'laser':
                      projW = 6;
                      projH = 32;
                      br = BorderRadius.circular(3);
                      grad = const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0xFFDD88FF),
                          Color(0xFFAA00FF),
                          Color(0xFF6600CC),
                          Color(0x006600CC),
                        ],
                        stops: [0.0, 0.5, 0.8, 1.0],
                      );
                      projShadows = [
                        BoxShadow(
                          color: Color(0xFFBB44FF),
                          blurRadius: 14,
                          spreadRadius: 3,
                        ),
                        BoxShadow(
                          color: Color(0x449900FF),
                          blurRadius: 28,
                          spreadRadius: 10,
                        ),
                      ];
                      break;
                    default:
                      projW = 14;
                      projH = 14;
                      br = BorderRadius.circular(7);
                      grad = const RadialGradient(
                        colors: [Color(0xFFFFDD44), Color(0xFFFF6600)],
                      );
                      projShadows = [
                        BoxShadow(color: Color(0x99FF4400), blurRadius: 20),
                      ];
                  }
                  return Positioned(
                    top: screenH * proj.y,
                    left: screenW * proj.x - projW / 2,
                    child: Container(
                      width: projW,
                      height: projH,
                      decoration: BoxDecoration(
                        borderRadius: br,
                        gradient: grad,
                        boxShadow: projShadows,
                      ),
                    ),
                  );
                }),
              ],
              // === ENEMY FORMATIONS ===
              if (_enemyFormation != null && _enemyFormation!.isActive)
                ...EnemyFormationLayer.buildChildren(
                  formation: _enemyFormation!,
                  screenWidth: screenW,
                  screenHeight: screenH,
                  drawEnemyBullets: false,
                ),
              // === FLEEING ACE SHIP ===
              if (_ace != null) _buildAce(),
              // Glow + particles above sprites: plasma bolts, explosions,
              // sparks, smoke trails, enemy bullets
              Positioned.fill(
                child: IgnorePointer(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: VfxPainter(_vfx, under: false),
                    ),
                  ),
                ),
              ),
              // floating texts for collected rewards / damage numbers — on top of boss
              ..._floatingTexts.map(
                (ft) => _AnimatedDamageText(key: ValueKey(ft.id), ft: ft),
              ),
              // === DRONES ===
              if (!_showLevelOver && !_preRun && _drones.isNotEmpty)
                Positioned.fill(
                  child: IgnorePointer(child: _buildDroneLayer()),
                ),
              // === HUD — always on top of all game objects ===
              // === ROCKET HUD (bottom-right) ===
              // === CONTROLS: move left/right (bottom-left), fire (bottom-right) ===
              if (!_preRun &&
                  !_showLevelOver &&
                  !_showCardSelection &&
                  !_podDead) ...[
                Positioned(
                  left: 10,
                  bottom: 18,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildMoveArrow(-1),
                      const SizedBox(width: 6),
                      _buildMoveArrow(1),
                    ],
                  ),
                ),
                Positioned(right: 16, bottom: 18, child: _buildFireButton()),
              ],
              if (_rocketLevel >= 1 && !_showLevelOver && !_preRun)
                Positioned(
                  top: screenH * 0.5 - 18,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.deepOrangeAccent.withValues(alpha: 0.6),
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Image.asset(
                          'assets/images/level-assets/missile.png',
                          width: 24,
                          height: 24,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${((1200 - (_rocketFrameCount % 1200)) / 60).ceil()}s',
                          style: const TextStyle(
                            color: Colors.deepOrangeAccent,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            shadows: [
                              Shadow(blurRadius: 4, color: Colors.black),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              // === NORMAL OYUN UI ===
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 500),
                  opacity: _headerVisible ? 1.0 : 0.0,
                  child: IgnorePointer(
                    ignoring: !_headerVisible,
                    child: Listener(
                      behavior: HitTestBehavior.translucent,
                      onPointerDown: (_) {},
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              const Color(0xFF000C1A).withValues(alpha: 0.94),
                              const Color(0xFF001030).withValues(alpha: 0.58),
                              Colors.transparent,
                            ],
                            stops: const [0.0, 0.72, 1.0],
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            LevelHeader(
                              coins: _coins,
                              reach: _currentReach,
                              coinKey: _coinTargetKey,
                              shieldController: _shieldController,
                              onExit: () {
                                _clearGameState();
                                Navigator.pushReplacementNamed(
                                  context,
                                  '/menu',
                                );
                              },
                            ),
                            if (!_showLevelOver)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  15,
                                  0,
                                  15,
                                  0,
                                ),
                                child: FuelBar(
                                  horizontal: true,
                                  fuelPercent: _fuelPercent,
                                  shieldController: _shieldController,
                                ),
                              ),
                            if (!_showLevelOver)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  15,
                                  6,
                                  15,
                                  0,
                                ),
                                child: _buildHullBar(),
                              ),
                            // Seçilmiş tüm kartlar (aktif + pasif)
                            Builder(
                              builder: (_) {
                                if (_showLevelOver) {
                                  return const SizedBox.shrink();
                                }
                                final pickedCards = allPowerCards
                                    .where((c) => _cards.has(c.id))
                                    .toList();
                                if (pickedCards.isEmpty) {
                                  return const SizedBox.shrink();
                                }
                                return Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    15,
                                    6,
                                    15,
                                    0,
                                  ),
                                  child: Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    children: pickedCards
                                        .map(
                                          (c) => c.isActive
                                              ? _buildActiveCardButton(c)
                                              : _buildPassiveCardBadge(c),
                                        )
                                        .toList(),
                                  ),
                                );
                              },
                            ),
                            const SizedBox(
                              height: 32,
                            ), // fade-out breathing room
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              // === GÖREVLER BUTONU (orta-sol) ===
              if (!_showLevelOver)
                Positioned(
                  left: 8,
                  top: screenH * 0.5 - 36,
                  child: TasksWidget(
                    refreshTrigger: _taskRefresh,
                    currentReach: _currentReach,
                    buttonSize: 40,
                    onModalOpened: _pauseForTaskModal,
                    onModalClosed: _resumeAfterTaskModal,
                  ),
                ),
              // === CARD SELECTION OVERLAY ===
              if (_showCardSelection && _offeredCards.isNotEmpty)
                CardSelectionOverlay(
                  cards: _offeredCards,
                  runState: _cards,
                  onCardSelected: _onCardPicked,
                ),
              if (_showLevelOver)
                Positioned.fill(
                  child: LevelOver(
                    earnedCoins: _coins,
                    chestCoins: _pendingChestCoins,
                    reachedKm: _currentReach.toDouble(),
                    onPlayAgain: _onPlayAgain,
                    onMenu: _onMenu,
                    onFeedback: _onFeedback,
                    onWatchAd: _onWatchAd,
                    onWatchChestAd: _onWatchChestAd,
                    isChestLoading: _isChestAdInProgress,
                    isTripleLoading: _isTripleAdInProgress,
                  ),
                ),
              // Yakıt satın alma teklifi
              if (_showRefuelOffer && !_showLevelOver)
                Positioned.fill(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
                    child: Container(
                      color: Colors.black.withValues(alpha: 0.60),
                      child: Center(
                        child: Container(
                          width: 300,
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Yanıp sönen yakıt ikonu
                              Container(
                                width: 76,
                                height: 76,
                                decoration: BoxDecoration(
                                  color: Colors.orange.withValues(alpha: 0.15),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.orangeAccent,
                                    width: 2.5,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.orangeAccent.withValues(
                                        alpha: 0.5,
                                      ),
                                      blurRadius: 20,
                                      spreadRadius: 4,
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  Icons.local_gas_station,
                                  color: Colors.orangeAccent,
                                  size: 40,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Text(
                                AppLocalizations.of(
                                  context,
                                )!.refuel_offer_title,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.orangeAccent,
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.2,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                AppLocalizations.of(context)!.refuel_offer_desc,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 14,
                                  height: 1.5,
                                ),
                              ),
                              const SizedBox(height: 16),
                              // Fiyat rozeti
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.amber.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(24),
                                  border: Border.all(
                                    color: Colors.amber,
                                    width: 1.5,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.monetization_on,
                                      color: Colors.amber,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      '$_refuelPrice',
                                      style: const TextStyle(
                                        color: Colors.amber,
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Text(
                                      AppLocalizations.of(
                                        context,
                                      )!.refuel_balance(_availableGold.toInt()),
                                      style: TextStyle(
                                        color: _availableGold >= _refuelPrice
                                            ? Colors.white60
                                            : Colors.redAccent,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 20),
                              // Satın Al butonu
                              ShinyBlueContainer(
                                width: 200,
                                height: 50,
                                borderRadius: BorderRadius.circular(8),
                                child: Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(8),
                                    onTap: _availableGold >= _refuelPrice
                                        ? _handleRefuelBuy
                                        : null,
                                    child: Center(
                                      child: Text(
                                        AppLocalizations.of(
                                          context,
                                        )!.refuel_buy,
                                        style: TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.bold,
                                          color: _availableGold >= _refuelPrice
                                              ? Colors.white
                                              : Colors.white38,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              // Hayır butonu
                              TextButton(
                                onPressed: _handleRefuelDecline,
                                child: Text(
                                  AppLocalizations.of(context)!.refuel_decline,
                                  style: const TextStyle(
                                    color: Colors.white54,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              // Pre-run modal: shown when entering the level before the run starts
              if (_preRun)
                Positioned.fill(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
                    child: Container(
                      color: Colors.black.withValues(alpha: 0.35),
                      child: Center(
                        child: Container(
                          width: 300,
                          padding: const EdgeInsets.all(16),

                          child: Builder(
                            builder: (context) {
                              final List<Widget> children = [];
                              if (_showLevelTutorial) {
                                children.add(
                                  LevelTutorial(
                                    level: 1,
                                    onGotIt: () {
                                      setState(() {
                                        _showLevelTutorial = false;
                                      });
                                    },
                                  ),
                                );
                              } else {
                                children.addAll([
                                  NoDangerRockAd(
                                    adManager: _adManager,
                                    onActivated: () {
                                      setState(
                                        () => _dangerRocksRemoved = true,
                                      );
                                      _startRun();
                                    },
                                  ),
                                  const SizedBox(height: 5),
                                  ShinyBlueContainer(
                                    width: 160,
                                    height: 48,
                                    borderRadius: BorderRadius.circular(8),
                                    child: Material(
                                      color: Colors.transparent,
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(8),
                                        onTap: () {
                                          _startRun();
                                        },
                                        child: Center(
                                          child: Text(
                                            AppLocalizations.of(context)!.play,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 18,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ]);
                              }
                              if (children.isEmpty) {
                                return const SizedBox.shrink();
                              }
                              return Column(
                                mainAxisSize: MainAxisSize.min,
                                children: children,
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Hasar sayısı efekti: vurulan noktada belirir, rastgele yöne hareket eder,
/// dönerken kaybolur (fade out). Renk beyaz, hem damage hem reward için.
class _AnimatedDamageText extends StatefulWidget {
  final FloatingText ft;

  const _AnimatedDamageText({super.key, required this.ft});

  @override
  State<_AnimatedDamageText> createState() => _AnimatedDamageTextState();
}

class _AnimatedDamageTextState extends State<_AnimatedDamageText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _fade;
  late final double _dx;
  late final double _dy;
  late final double _endAngle;

  @override
  void initState() {
    super.initState();
    final rng = Random(widget.ft.id);
    // Rastgele yatay ±30px, dikey 30-60px yukarı
    _dx = (rng.nextDouble() - 0.5) * 60.0;
    _dy = -(30.0 + rng.nextDouble() * 30.0);
    _endAngle = (rng.nextDouble() - 0.5) * 0.5; // ±~15°

    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();

    // Fade out son %60'ta başlar
    _fade = Tween<double>(
      begin: 1.0,
      end: 0.0,
    ).animate(CurvedAnimation(parent: _ctrl, curve: const Interval(0.4, 1.0)));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isCrit = widget.ft.isCrit;
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) {
        final t = _ctrl.value;
        return Positioned(
          left: widget.ft.x + _dx * t - (isCrit ? 28 : 18),
          top: widget.ft.y + _dy * t - 10,
          child: FadeTransition(
            opacity: _fade,
            child: Transform.rotate(
              angle: _endAngle * t,
              child: isCrit
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '⚡ KRİT!',
                          style: TextStyle(
                            color: const Color(0xFFFFE033),
                            fontWeight: FontWeight.w900,
                            fontSize: 11,
                            shadows: [
                              Shadow(
                                blurRadius: 8,
                                color: Colors.orange.withValues(alpha: 0.9),
                              ),
                              const Shadow(blurRadius: 2, color: Colors.black),
                            ],
                          ),
                        ),
                        Text(
                          widget.ft.text,
                          style: TextStyle(
                            color: const Color(0xFFFFE033),
                            fontWeight: FontWeight.w900,
                            fontSize: 19,
                            shadows: [
                              Shadow(
                                blurRadius: 10,
                                color: Colors.orange.withValues(alpha: 0.8),
                              ),
                              const Shadow(
                                blurRadius: 3,
                                color: Colors.black87,
                              ),
                            ],
                          ),
                        ),
                      ],
                    )
                  : Text(
                      widget.ft.text,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                        shadows: [
                          Shadow(blurRadius: 6, color: Colors.black87),
                          Shadow(blurRadius: 2, color: Colors.black),
                        ],
                      ),
                    ),
            ),
          ),
        );
      },
    );
  }
}
