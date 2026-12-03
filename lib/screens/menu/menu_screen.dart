import 'package:pod_fighter/models/pilot_avatars.dart';
import 'package:pod_fighter/l10n/app_localizations.dart';
import 'package:pod_fighter/widgets/skin_widget/shield_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/monetization/rewarded_ad_service.dart';
import 'dart:math' as math;
import '../../services/audio_service.dart';
import '../../services/storage_service.dart';
import '../../models/game_models.dart';
import '../../models/player_profile.dart';
import '../../models/skin_models.dart';
import '../shops/coin_shop_screen.dart';
import '../../widgets/dialogs/ad_chain_holographic_dialog.dart';
import '../../widgets/dialogs/holographic_tab_dialog.dart';
import '../../widgets/hud/layer/menu_profile_card.dart';
import '../../widgets/dialogs/story_info_tab_dialog.dart';
import '../../widgets/tutorial/onboarding_tutorial.dart';
import '../../widgets/dialogs/promo_popup.dart';
import '../../services/lives_service.dart';
import 'hangar_view.dart';

class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late AnimationController _fadeController;
  late AnimationController _floatController;
  late AnimationController _glowController;
  late AnimationController _buttonFloatController;
  late AnimationController _pulseController;
  final AudioService _audioService = AudioService();
  final ShieldController _shieldController = ShieldController();

  // Coin sistemi
  SpaceCoinSystem coinSystem = SpaceCoinSystem();
  DistanceGoalSystem goalSystem = DistanceGoalSystem();
  int _dailyAdRemaining = 0;

  // Sektör sistemi
  double _kumulatifKm = 0.0;
  List<int> _tamamlananlar = [];
  PlayerProfileSnapshot? _profile;
  bool _isProfileExpanded = false;

  bool _hasNewSkinCard = false;

  // Aktif pod ve silah seviyesi
  String _activePodAsset = defaultPodSkinAssetPath;
  String _activePodName = defaultPodSkinName;
  String _activePodId = defaultPodSkinId;
  int _menuWeaponLevel = 0;
  int _menuSpeedLevel = 0;
  int _menuGoldLevel = 0;
  int _menuRocketLevel = 0;

  // Can sistemi
  int _lives = StorageService.livesMax;
  int _livesNextRegenMs = 0;

  // Onboarding tutorial (-1=kapalı, 0=hint butonu, 2=start butonu)
  int _onboardingStep = -1;
  final GlobalKey _hintBtnKey = GlobalKey();
  final GlobalKey _startBtnKey = GlobalKey();

  static const int _dailyAdMax = 5;

  Object? object;
  double rotationY = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshMenuData();
    _loadSoundSettings();
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );

    _floatController = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    )..repeat(reverse: true);

    // Particle background removed: using static menu cover image instead

    // Glow için controller
    _glowController = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    )..repeat();

    _buttonFloatController = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    )..repeat();

    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 900),
      vsync: this,
    )..repeat(reverse: true);

    _fadeController.forward();
    // load daily ad state and ad service
    _loadDailyAdState();
    if (!kIsWeb) {
      RewardedAdService.instance.initialize();
    }
    _initShieldStateLog();
    // _checkOnboarding(); // Onboarding tutorial devre dışı
    _initLives();
  }

  Future<void> _loadDailyAdState() async {
    final prefs = await SharedPreferences.getInstance();
    final last = prefs.getString('dailyAdLastReset') ?? '';
    final today = DateTime.now().toIso8601String().split('T').first;
    if (last != today) {
      await prefs.setString('dailyAdLastReset', today);
      await prefs.setInt('dailyAdRemaining', _dailyAdMax);
    }
    setState(() {
      _dailyAdRemaining = prefs.getInt('dailyAdRemaining') ?? _dailyAdMax;
    });
  }

  Future<void> _decrementDailyAd() async {
    final prefs = await SharedPreferences.getInstance();
    final current = (prefs.getInt('dailyAdRemaining') ?? _dailyAdMax) - 1;
    final value = current.clamp(0, _dailyAdMax);
    await prefs.setInt('dailyAdRemaining', value);
    setState(() => _dailyAdRemaining = value);
  }

  Future<void> _loadSkinCardBadge() async {
    final cards = await StorageService.getSkinCardsRaw();
    final hasNew = cards.any((c) => !(c['isOpened'] as bool? ?? false));
    if (!mounted) return;
    setState(() => _hasNewSkinCard = hasNew);
  }

  Future<void> _loadCoinAndGoalSystem() async {
    final coins = await StorageService.getSpaceCoins();
    // pod_speed_level is the authoritative source; goalUpgradeLevel may be stale (never saved)
    final upgradeLevel = await StorageService.getInt('pod_speed_level') ?? 0;
    final currentGoal = await StorageService.getCurrentGoalKm();
    final kumulatif = await StorageService.getKumulatifMesafe();
    final tamamlanan = await StorageService.getTamamlananSektorler();
    final weaponLevel = await StorageService.getInt('weapon_level') ?? 0;
    final storedSkinId = await StorageService.getActiveSkin();
    // Boş kayıt = Standart Pod (yükseltmeleri '__default__' altında tutulur)
    final activeSkinId = (storedSkinId == null || storedSkinId.isEmpty)
        ? defaultPodSkinId
        : storedSkinId;
    final activeSkin = allPodSkins()
        .where((s) => s.id == activeSkinId)
        .firstOrNull;
    final speedLevel =
        await StorageService.getPodUpgradeLevel(activeSkinId, 'speed') ??
        upgradeLevel;
    final goldLevel =
        await StorageService.getPodUpgradeLevel(activeSkinId, 'gold') ?? 0;
    final rocketLevel =
        await StorageService.getPodUpgradeLevel(activeSkinId, 'rocket') ?? 0;

    setState(() {
      coinSystem = SpaceCoinSystem(totalCoins: coins);
      goalSystem = DistanceGoalSystem(
        upgradeLevel: upgradeLevel,
        currentGoalKm: currentGoal,
      );
      _kumulatifKm = kumulatif;
      _tamamlananlar = tamamlanan;
      _menuWeaponLevel = weaponLevel;
      _menuSpeedLevel = speedLevel;
      _menuGoldLevel = goldLevel;
      _menuRocketLevel = rocketLevel;
      _activePodAsset = activeSkin?.assetPath ?? defaultPodSkinAssetPath;
      _activePodName = activeSkin?.name ?? defaultPodSkinName;
      _activePodId = activeSkin?.id ?? defaultPodSkinId;
    });
  }

  Future<void> _loadProfileData() async {
    final profile = await PlayerProfileSnapshot.load();
    if (!mounted) return;
    setState(() => _profile = profile);
  }

  Future<void> _refreshMenuData() async {
    await Future.wait([
      _loadCoinAndGoalSystem(),
      _loadSkinCardBadge(),
      _loadProfileData(),
    ]);
  }

  Future<void> _saveProfile(String name, String? avatarSkinId) async {
    await StorageService.setPlayerName(name);
    await StorageService.setProfileAvatarSkinId(avatarSkinId);
    await _loadProfileData();
  }

  Future<void> _openProfileSheet() async {
    final profile = _profile;
    if (profile == null) return;

    await _playButtonSound();
    if (!mounted) return;

    await Navigator.of(context).push<void>(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 220),
        reverseTransitionDuration: const Duration(milliseconds: 180),
        transitionsBuilder: (c, a, _, child) =>
            FadeTransition(opacity: a, child: child),
        pageBuilder: (sheetContext, _, _) => PlayerProfileSheet(
          profile: profile,
          onSave: _saveProfile,
          onOpenCollection: () async {
            await Navigator.pushNamed(context, '/skin_collection');
            _collapseProfileCard();
            await _refreshMenuData();
          },
          onOpenFleet: _openPodFleet,
          onOpenStoryInfo: _openStoryInfo,
        ),
      ),
    );
  }

  void _collapseProfileCard() {
    if (!_isProfileExpanded) return;
    setState(() => _isProfileExpanded = false);
  }

  Future<void> _openCoinShop() async {
    await _playButtonSound();
    if (!mounted) return;

    await Navigator.of(context).push(
      _SquareWipeRoute(
        page: CoinShopScreen(
          coinSystem: SpaceCoinSystem(totalCoins: coinSystem.totalCoins),
          onPurchase: _refreshMenuData,
        ),
      ),
    );
    _collapseProfileCard();
    await _refreshMenuData();
  }

  Future<void> _openSkinCollection() async {
    await _playButtonSound();
    if (!mounted) return;

    await Navigator.pushNamed(context, '/skin_collection');
    _collapseProfileCard();
    await _refreshMenuData();
    await _maybeShowReturnPopup();
  }

  Future<void> _openStoryInfo() async {
    await _playButtonSound();
    if (!mounted) return;

    await showDialog(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) => const StoryInfoTabDialog(),
    );
  }

  Future<void> _openPodFleet() async {
    await _playButtonSound();
    if (!mounted) return;

    await Navigator.pushNamed(context, '/pod_fleet');
    _collapseProfileCard();
    await _refreshMenuData();
    await _maybeShowReturnPopup();
  }

  Future<void> _playButtonSound() async {
    await _audioService.playButtonSound();
  }

  Future<void> _loadSoundSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final soundEnabled = prefs.getBool('soundEnabled') ?? true;
    _audioService.soundEnabled = soundEnabled;
    await _audioService.playMusic('menu');
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    // Uygulama ön plana geldiğinde menü müziğini çal ve profili kapat
    if (state == AppLifecycleState.resumed) {
      _ensureMenuMusicPlaying();
      _refreshMenuData();
      _collapseProfileCard(); // Herhangi bir sayfadan dönerken profili daralt
    }
  }

  void _ensureMenuMusicPlaying() async {
    final prefs = await SharedPreferences.getInstance();
    final soundEnabled = prefs.getBool('soundEnabled') ?? true;

    if (soundEnabled) {
      // Eğer menü müziği çalmıyorsa, çal
      if (_audioService.currentMusic != 'menu' ||
          !_audioService.isMusicPlaying) {
        await _audioService.playMusic('menu');
      } else {}
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _fadeController.dispose();
    _floatController.dispose();
    // particle controller removed
    _glowController.dispose();
    _buttonFloatController.dispose();
    _pulseController.dispose();
    // dispose shield controller
    try {
      _shieldController.dispose();
    } catch (_) {}
    LivesService.instance.lives.removeListener(_onLivesChanged);
    LivesService.instance.msUntilNext.removeListener(_onLivesChanged);
    // AudioService singleton olduğu için dispose etmiyoruz
    super.dispose();
  }

  Future<void> _startMission() async {
    await _playButtonSound();
    if (!mounted) return;
    final consumed = await LivesService.instance.tryConsumeLife();
    if (!consumed) {
      if (mounted) await _showNoLivesDialog();
      return;
    }
    if (!mounted) return;
    await Navigator.pushNamed(context, '/game_screen');
    await _refreshMenuData();
    await _maybeShowReturnPopup();
  }

  Future<void> _openQuestsDialog() async {
    await _playButtonSound();
    if (!mounted) return;
    await showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => HolographicTabDialog(
        coinSystem: coinSystem,
        goalSystem: goalSystem,
        kumulatifKm: _kumulatifKm,
        tamamlananlar: _tamamlananlar,
        onSystemsChanged: (newCoin, newGoal) {
          setState(() {
            coinSystem = newCoin;
            goalSystem = newGoal;
          });
        },
      ),
    );
    await _refreshMenuData();
  }

  Future<void> _openSettings() async {
    await _playButtonSound();
    if (!mounted) return;
    await Navigator.pushNamed(context, '/settings');
    await _refreshMenuData();
  }

  /// Hangar arrows: switch the active pod among the owned ones.
  Future<void> _cyclePod(int dir) async {
    await _playButtonSound();
    final owned = await StorageService.getOwnedPodSkins();
    final ids = <String>[
      defaultPodSkinId,
      ...allPodSkins().map((s) => s.id).where(owned.contains),
    ];
    if (ids.length < 2) return;
    final cur = ids.indexOf(_activePodId);
    final next = ids[((cur < 0 ? 0 : cur) + dir) % ids.length];
    await StorageService.setActiveSkin(next);
    await _refreshMenuData();
  }

  Future<void> _onShieldTap() async {
    if (_shieldController.isAvailable) return;
    await _onWatchAdGrantShieldPressed();
  }

  @override
  Widget build(BuildContext context) {
    final profile = _profile;
    final isDefaultPod = _activePodId == defaultPodSkinId;
    return Scaffold(
      backgroundColor: const Color(0xFF050B1A),
      body: Stack(
        children: [
          Positioned.fill(
            child: ValueListenableBuilder<bool>(
              valueListenable: _shieldController.available,
              builder: (context, shieldOn, _) => HangarView(
                backgroundAsset: 'assets/images/hangar/hangar_bg.jpg',
                playerName: profile?.displayName ?? '',
                playerLevel: profile?.level ?? 1,
                levelProgress: profile?.levelProgress ?? 0,
                avatarAsset: (profile == null || profile.usesDefaultAvatar)
                    ? null
                    : PilotAvatars.helmetFor(profile.avatarSkinId),
                coins: coinSystem.totalCoins.floor(),
                lives: _lives,
                maxLives: StorageService.livesMax,
                livesCountdown: _livesCountdownText(),
                podName: _activePodName,
                podDescription: podDescriptionById(_activePodId),
                podAsset: isDefaultPod ? null : _activePodAsset,
                canCyclePods: true,
                shieldAvailable: shieldOn,
                questsBadge:
                    goalSystem.canUpgrade() &&
                    coinSystem.totalCoins >= goalSystem.getUpgradeCost(),
                rewardsBadge: _hasNewSkinCard,
                startButtonKey: _startBtnKey,
                stats: [
                  HangarStat(
                    label: 'Silah Seviyesi',
                    levelText: 'Lv $_menuWeaponLevel/10',
                    level: _menuWeaponLevel,
                    maxLevel: 10,
                    color: const Color(0xFF4FD8FF),
                    iconAsset: 'assets/images/hangar/stat_weapon.png',
                    costLabel: _menuWeaponLevel < 10
                        ? '${200 + _menuWeaponLevel * 100}'
                        : null,
                    onTap: _openWeaponUpgradeDialog,
                  ),
                  HangarStat(
                    label: 'Yakıt Gücü',
                    levelText: 'Lv $_menuGoldLevel/5',
                    level: _menuGoldLevel,
                    maxLevel: 5,
                    color: const Color(0xFFFFC83A),
                    iconAsset: 'assets/images/hangar/stat_fuel.png',
                    costLabel: _menuGoldLevel < 5
                        ? '${120 + _menuGoldLevel * 60}'
                        : null,
                    onTap: _openGoldUpgradeDialog,
                  ),
                  HangarStat(
                    label: 'Mesafe',
                    levelText: 'Lv $_menuSpeedLevel/200',
                    level: _menuSpeedLevel,
                    maxLevel: 200,
                    color: const Color(0xFF5BE89A),
                    iconAsset: 'assets/images/hangar/stat_distance.png',
                    costLabel: _menuSpeedLevel < 200
                        ? '${DistanceGoalSystem.getUpgradeCostForLevel(_menuSpeedLevel).round()}'
                        : null,
                    onTap: _openSpeedUpgradeDialog,
                  ),
                  HangarStat(
                    label: 'Roket',
                    levelText: 'Lv $_menuRocketLevel/5',
                    level: _menuRocketLevel,
                    maxLevel: 5,
                    color: const Color(0xFFFF6B6B),
                    iconAsset: 'assets/images/hangar/stat_rocket.png',
                    costLabel: _menuRocketLevel < 5
                        ? '${300 + _menuRocketLevel * 150}'
                        : null,
                    onTap: _openRocketUpgradeDialog,
                  ),
                ],
                onProfile: _openProfileSheet,
                onFleet: _openPodFleet,
                onPrevPod: () => _cyclePod(-1),
                onNextPod: () => _cyclePod(1),
                onCoinPlus: _openCoinShop,
                onLivesPlus: _showLivesDialog,
                onStart: _startMission,
                onShield: _onShieldTap,
                onQuests: _openQuestsDialog,
                onRewards: _openSkinCollection,
                onSettings: _openSettings,
                onShop: _openCoinShop,
              ),
            ),
          ),
          if (_onboardingStep >= 0)
            Positioned.fill(
              child: OnboardingTutorialOverlay(
                step: _onboardingStep,
                hintButtonKey: _hintBtnKey,
                startButtonKey: _startBtnKey,
                onHintButtonTap: () async {
                  setState(() => _onboardingStep = 1);
                  await _openQuestsDialog();
                  if (mounted) setState(() => _onboardingStep = 2);
                },
                onStartButtonTap: () async {
                  await _finishOnboarding();
                  await _startMission();
                },
                onSkip: _finishOnboarding,
              ),
            ),
        ],
      ),
    );
  }

  // Initialize shield state from storage and log it
  Future<void> _initShieldStateLog() async {
    final available = await StorageService.isShieldAvailableToday();
    if (available) _shieldController.grant();
  }

  Future<void> _finishOnboarding() async {
    await StorageService.completeUpgradeOnboarding();
    if (mounted) setState(() => _onboardingStep = -1);
  }

  // ── Can sistemi ──
  void _initLives() {
    LivesService.instance.initialize().then((_) {
      if (!mounted) return;
      setState(() {
        _lives = LivesService.instance.lives.value;
        _livesNextRegenMs = LivesService.instance.msUntilNext.value;
      });
    });
    LivesService.instance.lives.addListener(_onLivesChanged);
    LivesService.instance.msUntilNext.addListener(_onLivesChanged);
  }

  void _onLivesChanged() {
    if (!mounted) return;
    setState(() {
      _lives = LivesService.instance.lives.value;
      _livesNextRegenMs = LivesService.instance.msUntilNext.value;
    });
  }

  String _livesCountdownText() {
    if (_livesNextRegenMs <= 0) return '--:--';
    final totalSec = _livesNextRegenMs ~/ 1000;
    final min = totalSec ~/ 60;
    final sec = totalSec % 60;
    return '${min.toString().padLeft(2, '0')}:${sec.toString().padLeft(2, '0')}';
  }

  Future<void> _openSpeedUpgradeDialog() async {
    await _playButtonSound();
    if (!mounted) return;

    final activeSkinId = _activePodId;

    final currentLevel =
        await StorageService.getPodUpgradeLevel(activeSkinId, 'speed') ??
        _menuSpeedLevel;
    if (currentLevel >= 200) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Mesafe maksimum seviyede!'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final cost = DistanceGoalSystem.getUpgradeCostForLevel(
      currentLevel,
    ).round();
    final nextGoal = DistanceGoalSystem.getGoalForLevel(currentLevel + 1);
    final currentCoins = coinSystem.totalCoins;

    if (currentCoins < cost) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Yetersiz altın. Gerekli: $cost, Mevcut: ${currentCoins.toStringAsFixed(0)}',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (!mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                const Color(0xFF0A2240).withValues(alpha: 0.95),
                const Color(0xFF061830).withValues(alpha: 0.98),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: const Color(0xFF69F0AE).withValues(alpha: 0.5),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF69F0AE).withValues(alpha: 0.15),
                blurRadius: 24,
                spreadRadius: 2,
              ),
            ],
          ),
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.place_outlined,
                color: Color(0xFF69F0AE),
                size: 36,
              ),
              const SizedBox(height: 12),
              const Text(
                'Mesafe Yükselt',
                style: TextStyle(
                  color: Color(0xFF69F0AE),
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Hedef mesafe ${nextGoal.toStringAsFixed(0)} km olacak',
                style: const TextStyle(color: Colors.white70, fontSize: 14),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.monetization_on,
                    color: Color(0xFFFFD740),
                    size: 18,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '$cost altın',
                    style: const TextStyle(
                      color: Color(0xFFFFD740),
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.of(ctx).pop(false),
                      child: const Text(
                        'İptal',
                        style: TextStyle(color: Colors.white54),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF69F0AE),
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () => Navigator.of(ctx).pop(true),
                      child: const Text(
                        'Yükselt',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (confirmed != true || !mounted) return;

    await StorageService.saveSpaceCoins(currentCoins - cost);
    await StorageService.setPodUpgradeLevel(
      activeSkinId,
      'speed',
      currentLevel + 1,
    );
    await StorageService.syncPodUpgradesToGameplay(activeSkinId);
    await _refreshMenuData();
  }

  Future<void> _openWeaponUpgradeDialog() async {
    await _playButtonSound();
    if (!mounted) return;

    final activeSkinId = _activePodId;

    final currentLevel =
        await StorageService.getPodUpgradeLevel(activeSkinId, 'weapon') ??
        _menuWeaponLevel;
    if (currentLevel >= 10) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Silah maksimum seviyede!'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final cost = 200 + currentLevel * 100;
    final currentCoins = coinSystem.totalCoins;

    if (currentCoins < cost) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Yetersiz altın. Gerekli: $cost, Mevcut: ${currentCoins.toStringAsFixed(0)}',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (!mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                const Color(0xFF0A2240).withValues(alpha: 0.95),
                const Color(0xFF061830).withValues(alpha: 0.98),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: const Color(0xFF39D2FF).withValues(alpha: 0.5),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF39D2FF).withValues(alpha: 0.15),
                blurRadius: 24,
                spreadRadius: 2,
              ),
            ],
          ),
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.bolt_rounded,
                color: Color(0xFF39D2FF),
                size: 36,
              ),
              const SizedBox(height: 12),
              const Text(
                'Silah Yükselt',
                style: TextStyle(
                  color: Color(0xFF39D2FF),
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Silah seviyesi ${currentLevel + 1}/10 olacak',
                style: const TextStyle(color: Colors.white70, fontSize: 14),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.monetization_on,
                    color: Color(0xFFFFD740),
                    size: 18,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '$cost altın',
                    style: const TextStyle(
                      color: Color(0xFFFFD740),
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.of(ctx).pop(false),
                      child: const Text(
                        'İptal',
                        style: TextStyle(color: Colors.white54),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF39D2FF),
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () => Navigator.of(ctx).pop(true),
                      child: const Text(
                        'Yükselt',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (confirmed != true || !mounted) return;

    await StorageService.saveSpaceCoins(currentCoins - cost);
    await StorageService.setPodUpgradeLevel(
      activeSkinId,
      'weapon',
      currentLevel + 1,
    );
    await StorageService.syncPodUpgradesToGameplay(activeSkinId);
    await _refreshMenuData();
  }

  Future<void> _openGoldUpgradeDialog() async {
    await _playButtonSound();
    if (!mounted) return;

    final activeSkinId = _activePodId;

    final currentLevel =
        await StorageService.getPodUpgradeLevel(activeSkinId, 'gold') ??
        _menuGoldLevel;
    if (currentLevel >= 5) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Altın Kazanma maksimum seviyede!'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final cost = 120 + currentLevel * 60;
    final currentCoins = coinSystem.totalCoins;

    if (currentCoins < cost) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Yetersiz altın. Gerekli: $cost, Mevcut: ${currentCoins.toStringAsFixed(0)}',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (!mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                const Color(0xFF0A2240).withValues(alpha: 0.95),
                const Color(0xFF061830).withValues(alpha: 0.98),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: const Color(0xFFFFD740).withValues(alpha: 0.5),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFFFD740).withValues(alpha: 0.15),
                blurRadius: 24,
                spreadRadius: 2,
              ),
            ],
          ),
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.monetization_on_outlined,
                color: Color(0xFFFFD740),
                size: 36,
              ),
              const SizedBox(height: 12),
              const Text(
                'Altın Kazanma Yükselt',
                style: TextStyle(
                  color: Color(0xFFFFD740),
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Altın kazanma seviyesi ${currentLevel + 1}/5 olacak',
                style: const TextStyle(color: Colors.white70, fontSize: 14),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.monetization_on,
                    color: Color(0xFFFFD740),
                    size: 18,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '$cost altın',
                    style: const TextStyle(
                      color: Color(0xFFFFD740),
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.of(ctx).pop(false),
                      child: const Text(
                        'İptal',
                        style: TextStyle(color: Colors.white54),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFFD740),
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () => Navigator.of(ctx).pop(true),
                      child: const Text(
                        'Yükselt',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (confirmed != true || !mounted) return;

    await StorageService.saveSpaceCoins(currentCoins - cost);
    await StorageService.setPodUpgradeLevel(
      activeSkinId,
      'gold',
      currentLevel + 1,
    );
    await StorageService.syncPodUpgradesToGameplay(activeSkinId);
    await _refreshMenuData();
  }

  Future<void> _openRocketUpgradeDialog() async {
    await _playButtonSound();
    if (!mounted) return;

    final activeSkinId = _activePodId;

    final currentLevel =
        await StorageService.getPodUpgradeLevel(activeSkinId, 'rocket') ??
        _menuRocketLevel;
    if (currentLevel >= 5) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Roket maksimum seviyede!'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final cost = 300 + currentLevel * 150;
    final currentCoins = coinSystem.totalCoins;

    if (currentCoins < cost) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Yetersiz altın. Gerekli: $cost, Mevcut: ${currentCoins.toStringAsFixed(0)}',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (!mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                const Color(0xFF0A2240).withValues(alpha: 0.95),
                const Color(0xFF061830).withValues(alpha: 0.98),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: const Color(0xFFFF6B6B).withValues(alpha: 0.5),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFFF6B6B).withValues(alpha: 0.15),
                blurRadius: 24,
                spreadRadius: 2,
              ),
            ],
          ),
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.rocket_launch_rounded,
                color: Color(0xFFFF6B6B),
                size: 36,
              ),
              const SizedBox(height: 12),
              const Text(
                'Roket Yükselt',
                style: TextStyle(
                  color: Color(0xFFFF6B6B),
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Roket seviyesi ${currentLevel + 1}/5 olacak',
                style: const TextStyle(color: Colors.white70, fontSize: 14),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset('assets/images/coin.png', width: 18, height: 18),
                  const SizedBox(width: 4),
                  Text(
                    '$cost altın',
                    style: const TextStyle(
                      color: Color(0xFFFFD740),
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.of(ctx).pop(false),
                      child: const Text(
                        'İptal',
                        style: TextStyle(color: Colors.white54),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFF6B6B),
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () => Navigator.of(ctx).pop(true),
                      child: const Text(
                        'Yükselt',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (confirmed != true || !mounted) return;

    await StorageService.saveSpaceCoins(currentCoins - cost);
    await StorageService.setPodUpgradeLevel(
      activeSkinId,
      'rocket',
      currentLevel + 1,
    );
    await StorageService.syncPodUpgradesToGameplay(activeSkinId);
    await _refreshMenuData();
  }

  Future<void> _showNoLivesDialog() async {
    bool loading = false;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF1A1A2E),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Row(
            children: [
              Text('❤️', style: TextStyle(fontSize: 22)),
              SizedBox(width: 8),
              Text(
                'Can Kalmadı',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Oyuna girmek için canın yok.\nReklam izleyerek 1 can kazanabilirsin.',
                style: TextStyle(color: Colors.white70),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                'Sonraki can: ${_livesCountdownText()}',
                style: const TextStyle(color: Colors.cyan, fontSize: 13),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text(
                'Kapat',
                style: TextStyle(color: Colors.white54),
              ),
            ),
            if (loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00BFFF),
                ),
                icon: const Icon(Icons.play_circle_fill),
                label: const Text('Reklam İzle (+1 Can)'),
                onPressed: () async {
                  setDialogState(() => loading = true);
                  bool ready = false;
                  try {
                    ready = await RewardedAdService.instance.ensureAdLoaded(
                      timeout: const Duration(seconds: 6),
                    );
                  } catch (_) {}
                  if (!ready) {
                    setDialogState(() => loading = false);
                    return;
                  }
                  bool rewarded = false;
                  try {
                    rewarded = await RewardedAdService.instance
                        .showRewardedAd();
                  } catch (_) {}
                  if (rewarded) {
                    await LivesService.instance.addLifeFromAd();
                  }
                  if (Navigator.of(dialogContext).canPop()) {
                    Navigator.of(dialogContext).pop();
                  }
                },
              ),
          ],
        ),
      ),
    );
  }

  /// Ana menüye başka bir sayfadan dönüldüğünde rasgele bir promo popup gösterir.
  Future<void> _maybeShowReturnPopup() async {
    if (!mounted) return;
    // Sayfa geçiş animasyonunun bitmesini bekle
    await Future.delayed(const Duration(milliseconds: 650));
    if (!mounted) return;
    await showRandomPromoPopup(
      context: context,
      coinSystem: coinSystem,
      onRefresh: _refreshMenuData,
      dailyAdRemaining: _dailyAdRemaining,
      onWatchAdChain: _onWatchAdPressed,
    );
    if (mounted) await _refreshMenuData();
  }

  Future<void> _onWatchAdPressed() async {
    await _playButtonSound();
    if (!mounted) return;

    bool dialogLoading = false;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AdChainHolographicDialog(
            steps: _buildAdChainSteps(),
            remainingAds: _dailyAdRemaining,
            isLoading: dialogLoading,
            onClose: () {
              if (!dialogLoading) Navigator.of(dialogContext).pop();
            },
            onWatchStep: (stepNumber) async {
              if (dialogLoading) return;
              setDialogState(() => dialogLoading = true);
              final reward = await _watchAdChainStep(stepNumber);
              if (!mounted) return;
              setDialogState(() => dialogLoading = false);

              if (reward == null) return;
              if (Navigator.of(dialogContext).canPop()) {
                Navigator.of(dialogContext).pop();
              }
              _showAdDialog(
                title: reward.title,
                message: reward.message,
                icon: reward.icon,
                showCoinBadge: reward.coinAmount > 0,
                coinAmount: reward.coinAmount,
              );
            },
          );
        },
      ),
    );
  }

  List<AdChainStepData> _buildAdChainSteps() {
    final currentStep = _dailyAdRemaining;
    return const [
      (5, 'Scout Cache', '+150 coin', Icons.monetization_on, Color(0xFF39D2FF)),
      (4, 'Booster Crate', '+250 coin', Icons.savings, Color(0xFF5BF0A5)),
      (3, 'Card Signal', '1 skin karti', Icons.style, Color(0xFFFFD166)),
      (
        2,
        'Deep Vault',
        '+400 coin',
        Icons.workspace_premium,
        Color(0xFFFF8A5B),
      ),
      (
        1,
        'Final Relay',
        '+700 coin + ozel skin karti',
        Icons.auto_awesome,
        Color(0xFFFF5FD2),
      ),
    ].map((step) {
      final stepNumber = step.$1;
      return AdChainStepData(
        stepNumber: stepNumber,
        title: step.$2,
        rewardText: step.$3,
        icon: step.$4,
        accentColor: step.$5,
        isCompleted: currentStep < stepNumber,
        isCurrent: currentStep == stepNumber,
      );
    }).toList();
  }

  Future<_AdChainReward?> _watchAdChainStep(int stepNumber) async {
    if (_dailyAdRemaining <= 0) {
      _showAdDialog(
        title: AppLocalizations.of(context)!.no_watches_left_title,
        message: AppLocalizations.of(context)!.no_watches_left_message,
        icon: Icons.hourglass_bottom,
      );
      return null;
    }

    if (stepNumber != _dailyAdRemaining) {
      _showAdDialog(
        title: 'Zincir Sirasi',
        message: 'Once aktif reklam adimini tamamlamalisin.',
        icon: Icons.lock_outline,
      );
      return null;
    }

    bool ready = false;
    try {
      ready = await RewardedAdService.instance.ensureAdLoaded(
        timeout: const Duration(seconds: 6),
      );
    } on MissingPluginException {
      ready = false;
    } catch (_) {
      ready = false;
    }

    if (!ready) {
      _showAdDialog(
        title: AppLocalizations.of(context)!.ad_loading_title,
        message: AppLocalizations.of(context)!.ad_loading_message,
        icon: Icons.hourglass_top,
      );
      return null;
    }

    bool rewarded = false;
    try {
      rewarded = await RewardedAdService.instance.showRewardedAd();
    } on MissingPluginException {
      rewarded = false;
    } catch (_) {
      rewarded = false;
    }

    if (!rewarded) {
      _showAdDialog(
        title: AppLocalizations.of(context)!.ad_unavailable_title,
        message: AppLocalizations.of(context)!.ad_unavailable_message,
        icon: Icons.error_outline,
      );
      return null;
    }

    final reward = await _grantAdChainReward(stepNumber);
    await _decrementDailyAd();
    await _refreshMenuData();
    return reward;
  }

  Future<_AdChainReward> _grantAdChainReward(int stepNumber) async {
    switch (stepNumber) {
      case 5:
        return _grantCoinReward(
          amount: 150,
          title: 'Scout Cache Acildi',
          message:
              'Zincirin ilk adimini tamamladin. 150 coin hesabina eklendi.',
        );
      case 4:
        return _grantCoinReward(
          amount: 250,
          title: 'Booster Crate Acildi',
          message: 'Ikinci reklam odulu olarak 250 coin kazandin.',
        );
      case 3:
        final card = await _grantSkinCardReward(
          preferredTypes: const ['elementary', 'normal'],
        );
        if (card.isRewardCard) {
          return _AdChainReward(
            title: 'Bonus Kart Geldi',
            message:
                'Koleksiyonuna ${card.rewardAmount} ${card.rewardType} odullu bir kart eklendi.',
            icon: Icons.redeem,
            coinAmount: 0,
          );
        }
        return _AdChainReward(
          title: 'Skin Karti Kazanildi',
          message:
              'Koleksiyonuna ${card.cardType} sinifinda yeni bir skin karti eklendi.',
          icon: Icons.style,
          coinAmount: 0,
        );
      case 2:
        return _grantCoinReward(
          amount: 400,
          title: 'Deep Vault Acildi',
          message: 'Dorduncu zincir odulunde 400 coin kazandin.',
        );
      case 1:
        await _grantCoins(700);
        final finalCard = await _grantSkinCardReward(
          preferredTypes: const [
            'legendary',
            'supernova',
            'elementary',
            'normal',
          ],
        );
        if (finalCard.isRewardCard) {
          return _AdChainReward(
            title: 'Final Relay Tamamlandi',
            message:
                '700 coin yaninda ${finalCard.rewardAmount} ${finalCard.rewardType} odullu kart koleksiyona eklendi.',
            icon: Icons.auto_awesome,
            coinAmount: 700,
          );
        }
        return _AdChainReward(
          title: 'Final Relay Tamamlandi',
          message:
              '700 coin ve ${finalCard.cardType} sinifinda ozel bir skin karti kazandin.',
          icon: Icons.auto_awesome,
          coinAmount: 700,
        );
      default:
        return _grantCoinReward(
          amount: 100,
          title: 'Odul Hazir',
          message: 'Standart odul olarak 100 coin eklendi.',
        );
    }
  }

  Future<_AdChainReward> _grantCoinReward({
    required int amount,
    required String title,
    required String message,
  }) async {
    await _grantCoins(amount);
    return _AdChainReward(
      title: title,
      message: message,
      icon: Icons.monetization_on,
      coinAmount: amount.toDouble(),
    );
  }

  Future<void> _grantCoins(int amount) async {
    final rewardAmount = amount.toDouble();
    coinSystem.addCoins(rewardAmount);
    await StorageService.addSpaceCoins(rewardAmount);
  }

  Future<SkinCard> _grantSkinCardReward({
    required List<String> preferredTypes,
  }) async {
    final ownedSkinIds = await StorageService.getOwnedPodSkins();
    final rawCards = await StorageService.getSkinCardsRaw();
    final pendingSkinIds = rawCards
        .map((card) => card['podSkinId'] as String?)
        .whereType<String>()
        .toSet();

    final allTypes = <String>[
      ...preferredTypes,
      'legendary',
      'supernova',
      'elementary',
      'normal',
    ];

    final seenTypes = <String>{};
    for (final type in allTypes) {
      if (!seenTypes.add(type)) continue;
      final pool = podSkinsForCardType(type)
          .where(
            (skin) =>
                !ownedSkinIds.contains(skin.id) &&
                !pendingSkinIds.contains(skin.id),
          )
          .toList();
      if (pool.isEmpty) continue;

      final chosenSkin = pool[math.Random().nextInt(pool.length)];
      final skinCard = SkinCard(
        id: 'ad_chain_${DateTime.now().millisecondsSinceEpoch}_${chosenSkin.id}',
        podSkinId: chosenSkin.id,
        cardType: type,
      );

      await StorageService.addSkinCard({
        'id': skinCard.id,
        'podSkinId': skinCard.podSkinId,
        'cardType': skinCard.cardType,
        'rewardType': skinCard.rewardType,
        'rewardAmount': skinCard.rewardAmount,
        'isOpened': skinCard.isOpened,
      });

      return skinCard;
    }

    final fallbackCard = createOverflowRewardCard(
      cardType: preferredTypes.isNotEmpty ? preferredTypes.first : 'normal',
      sourcePrefix: 'ad_chain_bonus',
      random: math.Random(),
    );

    await StorageService.addSkinCard({
      'id': fallbackCard.id,
      'podSkinId': fallbackCard.podSkinId,
      'cardType': fallbackCard.cardType,
      'rewardType': fallbackCard.rewardType,
      'rewardAmount': fallbackCard.rewardAmount,
      'isOpened': fallbackCard.isOpened,
    });

    return fallbackCard;
  }

  // Variant: show rewarded ad and grant a one-time shield for today
  Future<void> _onWatchAdGrantShieldPressed() async {
    await _playButtonSound();

    bool ready = false;
    try {
      ready = await RewardedAdService.instance.ensureAdLoaded(
        timeout: const Duration(seconds: 6),
      );
    } on MissingPluginException {
      ready = false;
    } catch (_) {
      ready = false;
    }
    if (!ready) {
      if (!mounted) return;
      showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          backgroundColor: Colors.grey.shade900,
          title: Text(
            AppLocalizations.of(c)!.ad_loading_title,
            style: TextStyle(color: Colors.white),
          ),
          content: Text(
            AppLocalizations.of(c)!.ad_loading_message,
            style: TextStyle(color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(c).pop(),
              child: Text(AppLocalizations.of(c)!.ok),
            ),
          ],
        ),
      );
      return;
    }

    bool rewarded = false;
    try {
      rewarded = await RewardedAdService.instance.showRewardedAd();
    } on MissingPluginException {
      rewarded = false;
    } catch (_) {
      rewarded = false;
    }

    if (rewarded) {
      try {
        await StorageService.setShieldGrantedToday();
        _shieldController.grant();
      } catch (_) {}
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.shield_granted_snack),
        ),
      );
    } else {
      if (!mounted) return;
      showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          backgroundColor: Colors.grey.shade900,
          title: Text(
            AppLocalizations.of(c)!.ad_unavailable_title,
            style: TextStyle(color: Colors.white),
          ),
          content: Text(
            AppLocalizations.of(c)!.ad_unavailable_message,
            style: TextStyle(color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(c).pop(),
              child: Text(AppLocalizations.of(c)!.ok),
            ),
          ],
        ),
      );
    }
  }

  void _showAdDialog({
    required String title,
    required String message,
    required IconData icon,
    bool showCoinBadge = false,
    double coinAmount = 0,
  }) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF0F2027), Color(0xFF2C5364)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white10),
          ),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [Colors.cyan.shade400, Colors.purple.shade300],
                  ),
                ),
                child: Icon(icon, color: Colors.white, size: 28),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      message,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
              if (showCoinBadge) ...[
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.yellow.shade700, Colors.orange.shade600],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.monetization_on,
                        color: Colors.white,
                        size: 18,
                      ),
                      Text(
                        '${coinAmount.toInt()}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _showLivesDialog() {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF0F2027), Color(0xFF2C5364)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white10),
          ),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [Colors.red.shade400, Colors.pink.shade300],
                  ),
                ),
                child: const Icon(
                  Icons.favorite,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Oyun Hakkı',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Mevcut: $_lives / ${StorageService.livesMax}',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Sonraki can: ${_livesCountdownText()}',
                      style: TextStyle(
                        color: Colors.cyan.withValues(alpha: 0.85),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Holografik Görev Yıldızı Painter
// ─────────────────────────────────────────────
class _AdChainReward {
  final String title;
  final String message;
  final IconData icon;
  final double coinAmount;

  const _AdChainReward({
    required this.title,
    required this.message,
    required this.icon,
    required this.coinAmount,
  });
}

// ─────────────────────────────────────────────
// Metalik + Sci-fi dönen halka butonu
// ─────────────────────────────────────────────
class MetallicScifiButton extends StatelessWidget {
  final double size;
  final Color baseColor;
  final Widget child;
  final Animation<double> glowAnim;

  const MetallicScifiButton({
    super.key,
    required this.size,
    required this.baseColor,
    required this.child,
    required this.glowAnim,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: glowAnim,
      builder: (context, _) {
        final t = glowAnim.value; // 0..1
        return CustomPaint(
          painter: _ScifiRingPainter(t: t, color: baseColor),
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                center: const Alignment(-0.35, -0.45),
                radius: 1.1,
                colors: [
                  Color.lerp(Colors.white, baseColor, 0.45)!,
                  baseColor,
                  Color.lerp(Colors.black, baseColor, 0.55)!,
                ],
                stops: const [0.0, 0.5, 1.0],
              ),
              boxShadow: [
                BoxShadow(
                  color: baseColor.withValues(alpha: 0.7),
                  blurRadius: 14 + 6 * math.sin(t * math.pi * 2).abs(),
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Center(child: child),
          ),
        );
      },
    );
  }
}

class _ScifiRingPainter extends CustomPainter {
  final double t;
  final Color color;

  const _ScifiRingPainter({required this.t, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 + 5.0;

    // Sabit arka halka
    final bgPaint = Paint()
      ..color = color.withValues(alpha: 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    canvas.drawCircle(center, radius, bgPaint);

    // Dönen parlak ark
    final arcRect = Rect.fromCircle(center: center, radius: radius);
    const arcLen = math.pi * 0.9; // 162 derece
    final startAngle = t * math.pi * 2;

    final glowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        startAngle: startAngle,
        endAngle: startAngle + arcLen,
        colors: [
          Colors.transparent,
          color.withValues(alpha: 0.3),
          Colors.white.withValues(alpha: 0.95),
          color.withValues(alpha: 0.3),
          Colors.transparent,
        ],
        stops: const [0.0, 0.2, 0.5, 0.8, 1.0],
      ).createShader(arcRect);
    canvas.drawArc(arcRect, startAngle, arcLen, false, glowPaint);

    // Kısa parlak ters ark (opp side, slower)
    final startAngle2 = -t * math.pi * 2 * 0.6 + math.pi;
    const arcLen2 = math.pi * 0.35;
    final glowPaint2 = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        startAngle: startAngle2,
        endAngle: startAngle2 + arcLen2,
        colors: [
          Colors.transparent,
          Colors.white.withValues(alpha: 0.7),
          Colors.transparent,
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(arcRect);
    canvas.drawArc(arcRect, startAngle2, arcLen2, false, glowPaint2);
  }

  @override
  bool shouldRepaint(_ScifiRingPainter old) => old.t != t || old.color != color;
}

class _SquareWipeRoute<T> extends PageRouteBuilder<T> {
  _SquareWipeRoute({required Widget page})
    : super(
        transitionDuration: const Duration(milliseconds: 1200),
        reverseTransitionDuration: const Duration(milliseconds: 520),
        pageBuilder: (context, animation, secondaryAnimation) => page,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final fade = CurvedAnimation(
            parent: animation,
            curve: const Interval(0.18, 1, curve: Curves.easeOutCubic),
          );
          return Stack(
            fit: StackFit.expand,
            children: [
              FadeTransition(opacity: fade, child: child),
              IgnorePointer(child: _SquareWipeOverlay(animation: animation)),
            ],
          );
        },
      );
}

class _SquareWipeOverlay extends StatelessWidget {
  final Animation<double> animation;

  const _SquareWipeOverlay({required this.animation});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth < 520 ? 5 : 7;
            final rows = constraints.maxHeight < 900 ? 9 : 11;
            final cellWidth = constraints.maxWidth / columns;
            final cellHeight = constraints.maxHeight / rows;

            return Stack(
              children: [
                for (var row = 0; row < rows; row++)
                  for (var col = 0; col < columns; col++)
                    _buildTile(
                      row: row,
                      col: col,
                      rows: rows,
                      columns: columns,
                      cellWidth: cellWidth,
                      cellHeight: cellHeight,
                    ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildTile({
    required int row,
    required int col,
    required int rows,
    required int columns,
    required double cellWidth,
    required double cellHeight,
  }) {
    final index = (row * columns) + col;
    final total = rows * columns;
    final start = (index / total) * 0.42;
    final end = (start + 0.42).clamp(0.0, 1.0);
    final reveal = CurvedAnimation(
      parent: animation,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    ).value;
    final cover = (1 - reveal).clamp(0.0, 1.0);
    final color = (row + col).isEven
        ? const Color(0xFF071425)
        : const Color(0xFF102A4A);

    return Positioned(
      left: col * cellWidth,
      top: row * cellHeight,
      width: cellWidth + 0.7,
      height: cellHeight + 0.7,
      child: cover <= 0
          ? const SizedBox.shrink()
          : Transform.scale(
              scale: cover,
              child: Opacity(
                opacity: 0.45 + (cover * 0.55),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: color,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.cyanAccent.withValues(
                          alpha: 0.06 * cover,
                        ),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
