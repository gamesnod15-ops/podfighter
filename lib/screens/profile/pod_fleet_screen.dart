import 'package:flutter/material.dart';
import 'package:pod_fighter/models/game_models.dart';
import 'package:pod_fighter/models/skin_models.dart';
import 'package:pod_fighter/services/storage_service.dart';

class PodFleetScreen extends StatefulWidget {
  const PodFleetScreen({super.key});

  @override
  State<PodFleetScreen> createState() => _PodFleetScreenState();
}

class _PodFleetScreenState extends State<PodFleetScreen>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;

  final List<_FleetPod> _fleetPods = [
    _FleetPod(
      skin: podSkinById(defaultPodSkinId),
      subtitle: 'Standart Destek Kabi',
      description:
          'Her pilota verilmiş temel savaş kabığı. Dengeli ve güvenilir.',
      stats: {'Atis': 60, 'Hiz': 60, 'Zirh': 60, 'Kontrol': 60},
      performance: 'Standart performans. Tüm koşullarda istikrarlı çalışır.',
      price: 0,
    ),
    _FleetPod(
      skin: podSkinById('skinpod-warmachine'),
      subtitle: 'Supernova Assault Frame',
      description:
          'Ağır gövdeli, yüksek dayanımlı ve saldırı odaklı bir avcı pod.',
      stats: {'Atis': 92, 'Hiz': 74, 'Zirh': 88, 'Kontrol': 69},
      performance:
          'Yakın ve orta mesafede agresif oyun için uygun. Hasar hissi daha kuvvetli.',
      price: 20000,
    ),
    _FleetPod(
      skin: podSkinById('skinpod-retro'),
      subtitle: 'Supernova Hunter Core',
      description:
          'Dengeli avcı profili. Manevra ve hasar arasında temiz bir denge kurar.',
      stats: {'Atis': 80, 'Hiz': 86, 'Zirh': 70, 'Kontrol': 84},
      performance:
          'Uzun koşularda stabil ilerler, hataya daha çok alan bırakır.',
      price: 30000,
    ),
    _FleetPod(
      skin: podSkinById('skinpod-p3roll'),
      subtitle: 'Supernova Interceptor',
      description:
          'Daha hafif ve daha seri bir pod. Kaçış ve hızlı ataklar için tasarlandı.',
      stats: {'Atis': 76, 'Hiz': 95, 'Zirh': 61, 'Kontrol': 91},
      performance:
          'Yüksek ritimli oyunlarda reaksiyon kabiliyetini öne çıkarır.',
      price: 50000,
    ),
  ];

  late final PageController _pageController;
  final Map<String, _PodUpgradeState> _upgradeStates = {};
  final Set<String> _unlockedPods = {};
  int _currentIndex = 0;
  bool _detailsVisible = false;
  String? _activeSkinId;
  double _coins = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 1.0);

    // Setup pulse animation for interactive feedback
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();

    _loadFleetData();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _loadFleetData() async {
    final podIds = _fleetPods.map((pod) => pod.skin.id).toList();
    await StorageService.migrateLegacyUpgradesToPods(podIds);
    String? activeSkinId = await StorageService.getActiveSkin();
    final coins = await StorageService.getSpaceCoins();
    final states = <String, _PodUpgradeState>{};
    // Default pod (index 0) is always unlocked; others require purchase
    final unlockedPods = <String>{_fleetPods[0].skin.id};

    // Eğer hiç aktif pod yoksa, Standart Pod'u aktif yap
    if (activeSkinId == null || activeSkinId.isEmpty) {
      await StorageService.setActiveSkin(_fleetPods[0].skin.id);
      activeSkinId = _fleetPods[0].skin.id;
    }

    for (final pod in _fleetPods) {
      states[pod.skin.id] = _PodUpgradeState(
        speedLevel:
            await StorageService.getPodUpgradeLevel(pod.skin.id, 'speed') ?? 0,
        goldLevel:
            await StorageService.getPodUpgradeLevel(pod.skin.id, 'gold') ?? 0,
        weaponLevel:
            await StorageService.getPodUpgradeLevel(pod.skin.id, 'weapon') ?? 0,
        rocketLevel:
            await StorageService.getPodUpgradeLevel(pod.skin.id, 'rocket') ?? 0,
      );
    }

    final initialIndex = _fleetPods.indexWhere((pod) => pod.skin.id == activeSkinId);

    if (!mounted) return;
    setState(() {
      _activeSkinId = activeSkinId;
      _coins = coins;
      _upgradeStates
        ..clear()
        ..addAll(states);
      _unlockedPods
        ..clear()
        ..addAll(unlockedPods);
      _currentIndex = initialIndex >= 0 ? initialIndex : 0;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _pageController.hasClients) {
        _pageController.jumpToPage(_currentIndex);
      }
    });
  }

  Future<void> _setActivePod(_FleetPod pod) async {
    await StorageService.setActiveSkin(pod.skin.id);
    await StorageService.syncPodUpgradesToGameplay(pod.skin.id);
    if (!mounted) return;
    setState(() => _activeSkinId = pod.skin.id);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${pod.skin.name} artık aktif pod.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _unlockPod(_FleetPod pod) async {
    if (_coins < pod.price) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${pod.skin.name} için ${pod.price} altın gerekiyor. ${(pod.price - _coins).toStringAsFixed(0)} altın eksik.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    await StorageService.saveSpaceCoins(_coins - pod.price);

    if (!mounted) return;
    setState(() {
      _coins -= pod.price;
      _unlockedPods.add(pod.skin.id);
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${pod.skin.name} başarıyla kilidi açıldı!'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _upgradeSelectedPod(String type) async {
    final pod = _fleetPods[_currentIndex];
    final currentState =
        _upgradeStates[pod.skin.id] ?? const _PodUpgradeState();
    final currentLevel = currentState.levelOf(type);
    final maxLevel = _maxLevelFor(type);
    if (maxLevel != null && currentLevel >= maxLevel) return;

    final cost = _upgradeCost(type, currentLevel);
    if (_coins < cost) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bu yükseltme için yeterli jeton yok.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final nextLevel = currentLevel + 1;
    await StorageService.saveSpaceCoins(_coins - cost);
    await StorageService.setPodUpgradeLevel(pod.skin.id, type, nextLevel);
    if (_activeSkinId == pod.skin.id) {
      await StorageService.syncPodUpgradesToGameplay(pod.skin.id);
    }

    if (!mounted) return;
    setState(() {
      _coins -= cost;
      _upgradeStates[pod.skin.id] = currentState.copyWithType(type, nextLevel);
    });
  }

  int _upgradeCost(String type, int currentLevel) {
    switch (type) {
      case 'speed':
        return DistanceGoalSystem.getUpgradeCostForLevel(currentLevel).round();
      case 'gold':
        return 120 + (currentLevel * 60);
      case 'weapon':
        return 200 + (currentLevel * 100);
      case 'rocket':
        return 300 + (currentLevel * 150);
      default:
        return 0;
    }
  }

  int? _maxLevelFor(String type) {
    switch (type) {
      case 'gold':
        return 5;
      case 'weapon':
        return 10;
      case 'rocket':
        return 5;
      case 'speed':
        return 200;
      default:
        return null;
    }
  }

  String _formatPrice(int price) {
    final str = price.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) buffer.write('.');
      buffer.write(str[i]);
    }
    return buffer.toString();
  }

  void _goLeft() {
    if (_currentIndex <= 0) return;
    _pageController.animateToPage(
      _currentIndex - 1,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  void _goRight() {
    if (_currentIndex >= _fleetPods.length - 1) return;
    _pageController.animateToPage(
      _currentIndex + 1,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  /// Width of the reference design the pod-fleet assets were drawn for.
  static const double _designWidth = 941;

  String _podImageFor(_FleetPod pod) => pod.skin.id == defaultPodSkinId
      ? '${_PodFleetAssets.dir}/pod.png'
      : pod.skin.assetPath;

  void _toggleDetails() => setState(() => _detailsVisible = !_detailsVisible);

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final s = media.size.width / _designWidth;
    final selectedPod = _fleetPods[_currentIndex];
    final selectedUpgrades =
        _upgradeStates[selectedPod.skin.id] ?? const _PodUpgradeState();
    final sheetOpen =
        _detailsVisible && _unlockedPods.contains(selectedPod.skin.id);

    return Scaffold(
      backgroundColor: const Color(0xFF020814),
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              '${_PodFleetAssets.dir}/arkaplan.png',
              fit: BoxFit.cover,
              filterQuality: FilterQuality.medium,
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0.0, 0.55, 1.0],
                    colors: [
                      Colors.transparent,
                      const Color(0xFF020A18).withValues(alpha: 0.25),
                      const Color(0xFF01060F).withValues(alpha: 0.85),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(36 * s, 20 * s, 46 * s, 0),
                  child: Row(
                    children: [
                      _PressableImage(
                        asset: '${_PodFleetAssets.dir}/geri.png',
                        width: 183 * s,
                        onTap: () => Navigator.of(context).pop(),
                      ),
                      const Spacer(),
                      Text(
                        'Pod Filosu',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 56 * s,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.2,
                          shadows: [
                            Shadow(
                              color: const Color(
                                0xFF39D2FF,
                              ).withValues(alpha: 0.35),
                              blurRadius: 18 * s,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      PageView.builder(
                        controller: _pageController,
                        itemCount: _fleetPods.length,
                        onPageChanged: (index) {
                          setState(() {
                            _currentIndex = index;
                            _detailsVisible = false;
                          });
                        },
                        itemBuilder: (context, index) => _buildPodPage(
                          _fleetPods[index],
                          index == _currentIndex,
                          s,
                        ),
                      ),
                      if (_currentIndex > 0)
                        Positioned(
                          left: 6 * s,
                          child: _PressableImage(
                            asset: '${_PodFleetAssets.dir}/sol.png',
                            width: 125 * s,
                            onTap: _goLeft,
                          ),
                        ),
                      if (_currentIndex < _fleetPods.length - 1)
                        Positioned(
                          right: 6 * s,
                          child: _PressableImage(
                            asset: '${_PodFleetAssets.dir}/sag.png',
                            width: 125 * s,
                            onTap: _goRight,
                          ),
                        ),
                    ],
                  ),
                ),
                // Bottom sheet: slides up from the bottom when the pod is
                // tapped, slides back down on tap / swipe down.
                AnimatedContainer(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  height: sheetOpen ? media.size.height * 0.5 : 0,
                  child: ClipRect(
                    child: AnimatedSlide(
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOutCubic,
                      offset: _detailsVisible
                          ? Offset.zero
                          : const Offset(0, 1.08),
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 220),
                        opacity: _detailsVisible ? 1 : 0,
                        child: IgnorePointer(
                          ignoring: !_detailsVisible,
                          child: _buildDetailsSheet(
                            selectedPod,
                            selectedUpgrades,
                            s,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPodPage(_FleetPod pod, bool isSelected, double s) {
    final unlocked = _unlockedPods.contains(pod.skin.id);
    return AnimatedScale(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      scale: isSelected ? 1.0 : 0.86,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _toggleDetails,
        child: Padding(
          padding: EdgeInsets.fromLTRB(110 * s, 12 * s, 110 * s, 18 * s),
          child: Column(
            children: [
              Expanded(child: _buildPodStage(pod, isSelected, s)),
              if (!_detailsVisible) ...[
                SizedBox(height: 18 * s),
                Text(
                  pod.skin.name,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 58 * s,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 6 * s),
                Text(
                  pod.subtitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: const Color(0xFF7FE6FF),
                    fontSize: 30 * s,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 28 * s),
                if (!unlocked)
                  _PriceButton(
                    label: _formatPrice(pod.price),
                    s: s,
                    onTap: () => _unlockPod(pod),
                  )
                else
                  _TapHint(controller: _pulseController, s: s),
                SizedBox(height: 30 * s),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPodStage(_FleetPod pod, bool isSelected, double s) {
    return LayoutBuilder(
      builder: (context, box) {
        final platformWidth = (box.maxWidth * 0.95).clamp(0.0, 620 * s);
        final platformHeight = platformWidth * 80 / 370;
        final glowSize = (box.maxHeight * 0.62).clamp(0.0, box.maxWidth);
        return Stack(
          alignment: Alignment.bottomCenter,
          clipBehavior: Clip.none,
          children: [
            Positioned(
              bottom: platformHeight * 0.18,
              child: Image.asset(
                '${_PodFleetAssets.dir}/isik_cizgisi.png',
                width: platformWidth * 1.35,
                fit: BoxFit.fill,
              ),
            ),
            Positioned(
              bottom: 0,
              child: Image.asset(
                '${_PodFleetAssets.dir}/platform.png',
                width: platformWidth,
                height: platformHeight,
                fit: BoxFit.fill,
              ),
            ),
            if (isSelected)
              Positioned(
                bottom: platformHeight * 0.5 + box.maxHeight * 0.06,
                child: AnimatedBuilder(
                  animation: _pulseController,
                  builder: (context, _) {
                    final t = _pulseController.value;
                    final size = glowSize * (0.9 + 0.1 * t);
                    return Container(
                      width: size,
                      height: size,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            const Color(
                              0xFF2EA8FF,
                            ).withValues(alpha: 0.30 + 0.10 * (1 - t)),
                            const Color(0xFF2EA8FF).withValues(alpha: 0.10),
                            const Color(0x002EA8FF),
                          ],
                          stops: const [0.0, 0.55, 1.0],
                        ),
                      ),
                    );
                  },
                ),
              ),
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              bottom: platformHeight * 0.42,
              child: Hero(
                tag: pod.skin.id,
                child: Image.asset(
                  _podImageFor(pod),
                  fit: BoxFit.contain,
                  alignment: Alignment.bottomCenter,
                  filterQuality: FilterQuality.medium,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDetailsSheet(
    _FleetPod pod,
    _PodUpgradeState upgrades,
    double s,
  ) {
    final isActive = _activeSkinId == pod.skin.id;
    final metrics = _upgradeMetrics(upgrades);
    final bodyStyle = TextStyle(
      color: Colors.white.withValues(alpha: 0.86),
      fontSize: 32 * s,
      height: 1.4,
    );

    return _NineSlice(
      asset: '${_PodFleetAssets.dir}/bos_ana_panel.png',
      imageSize: const Size(864, 660),
      centerSlice: const Rect.fromLTRB(72, 72, 792, 588),
      s: s,
      margin: EdgeInsets.fromLTRB(33 * s, 0, 33 * s, 18 * s),
      child: Column(
        children: [
          // Grab handle: swipe down (or tap) to close the sheet.
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _toggleDetails,
            onVerticalDragEnd: (details) {
              if ((details.primaryVelocity ?? 0) > 150) {
                setState(() => _detailsVisible = false);
              }
            },
            child: SizedBox(
              height: 34 * s,
              width: double.infinity,
              child: Center(
                child: Container(
                  width: 90 * s,
                  height: 7 * s,
                  decoration: BoxDecoration(
                    color: const Color(0xFF7FE6FF).withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(28 * s, 4 * s, 28 * s, 40 * s),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20 * s),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(child: Text(pod.description, style: bodyStyle)),
                        SizedBox(width: 20 * s),
                        _ActiveBadge(
                          active: isActive,
                          s: s,
                          onTap: isActive ? null : () => _setActivePod(pod),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 26 * s),
                  LayoutBuilder(
                    builder: (context, box) {
                      final gap = 18 * s;
                      final cardWidth = (box.maxWidth - gap * 2) / 3;
                      return Wrap(
                        spacing: gap,
                        runSpacing: gap,
                        children: [
                          for (final m in metrics)
                            SizedBox(
                              width: cardWidth,
                              child: _FleetStatCard(
                                icon: m.icon,
                                label: m.label,
                                value: m.value,
                                maxValue: m.maxValue,
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                  SizedBox(height: 34 * s),
                  Container(
                    height: 1.2,
                    margin: EdgeInsets.symmetric(horizontal: 20 * s),
                    color: const Color(0xFF39D2FF).withValues(alpha: 0.22),
                  ),
                  SizedBox(height: 26 * s),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20 * s),
                    child: Text(pod.performance, style: bodyStyle),
                  ),
                  SizedBox(height: 40 * s),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20 * s),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Pod Yükseltmeleri',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 36 * s,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        _CoinPill(amount: _coins, s: s),
                      ],
                    ),
                  ),
                  SizedBox(height: 20 * s),
                  for (final m in metrics) ...[
                    _UpgradeCard(
                      icon: m.icon,
                      title: m.label,
                      subtitle: m.summary,
                      level: m.value,
                      cost: _upgradeCost(m.type, m.value),
                      maxLevel: _maxLevelFor(m.type),
                      s: s,
                      onTap: () => _upgradeSelectedPod(m.type),
                    ),
                    SizedBox(height: 18 * s),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _speedSummary(int level) =>
      'Hedef mesafe ${DistanceGoalSystem.getGoalForLevel(level).toStringAsFixed(0)} km';
  String _goldSummary(int level) =>
      'Kazanç ${(1.0 + (level * 0.1)).toStringAsFixed(1)}x ile çarpılır';
  String _weaponSummary(int level) => level == 0
      ? 'Silah sistemi kapalı'
      : 'Ateş hızı ve süreklilik seviye $level';
  String _rocketSummary(int level) => level == 0
      ? 'Roket sistemi kapalı'
      : '20 sn roket, patlama gücü seviye $level';

  List<_FleetMetric> _upgradeMetrics(_PodUpgradeState upgrades) {
    return [
      _FleetMetric(
        type: 'speed',
        label: 'Mesafe',
        icon: '${_PodFleetAssets.dir}/ikon_mesafe.png',
        value: upgrades.speedLevel,
        maxValue: _maxLevelFor('speed') ?? 200,
        summary: _speedSummary(upgrades.speedLevel),
      ),
      _FleetMetric(
        type: 'gold',
        label: 'Altın',
        icon: '${_PodFleetAssets.dir}/ikon_altin.png',
        value: upgrades.goldLevel,
        maxValue: _maxLevelFor('gold') ?? 5,
        summary: _goldSummary(upgrades.goldLevel),
      ),
      _FleetMetric(
        type: 'weapon',
        label: 'Silah',
        icon: '${_PodFleetAssets.dir}/ikon_silah.png',
        value: upgrades.weaponLevel,
        maxValue: _maxLevelFor('weapon') ?? 10,
        summary: _weaponSummary(upgrades.weaponLevel),
      ),
      _FleetMetric(
        type: 'rocket',
        label: 'Roket',
        icon: '${_PodFleetAssets.dir}/ikon_roket.png',
        value: upgrades.rocketLevel,
        maxValue: _maxLevelFor('rocket') ?? 5,
        summary: _rocketSummary(upgrades.rocketLevel),
      ),
    ];
  }
}

class _PodFleetAssets {
  static const String dir = 'assets/images/pod-fleet';
}

class _FleetMetric {
  final String type;
  final String label;
  final String icon;
  final int value;
  final int maxValue;
  final String summary;

  const _FleetMetric({
    required this.type,
    required this.label,
    required this.icon,
    required this.value,
    required this.maxValue,
    required this.summary,
  });
}

class _FleetPod {
  final PodSkin skin;
  final String subtitle;
  final String description;
  final Map<String, int> stats;
  final String performance;
  final int price;

  const _FleetPod({
    required this.skin,
    required this.subtitle,
    required this.description,
    required this.stats,
    required this.performance,
    required this.price,
  });
}

class _PodUpgradeState {
  final int speedLevel;
  final int goldLevel;
  final int weaponLevel;
  final int rocketLevel;

  const _PodUpgradeState({
    this.speedLevel = 0,
    this.goldLevel = 0,
    this.weaponLevel = 0,
    this.rocketLevel = 0,
  });

  int levelOf(String type) {
    switch (type) {
      case 'speed':
        return speedLevel;
      case 'gold':
        return goldLevel;
      case 'weapon':
        return weaponLevel;
      case 'rocket':
        return rocketLevel;
      default:
        return 0;
    }
  }

  _PodUpgradeState copyWithType(String type, int level) {
    switch (type) {
      case 'speed':
        return _PodUpgradeState(
          speedLevel: level,
          goldLevel: goldLevel,
          weaponLevel: weaponLevel,
          rocketLevel: rocketLevel,
        );
      case 'gold':
        return _PodUpgradeState(
          speedLevel: speedLevel,
          goldLevel: level,
          weaponLevel: weaponLevel,
          rocketLevel: rocketLevel,
        );
      case 'weapon':
        return _PodUpgradeState(
          speedLevel: speedLevel,
          goldLevel: goldLevel,
          weaponLevel: level,
          rocketLevel: rocketLevel,
        );
      case 'rocket':
        return _PodUpgradeState(
          speedLevel: speedLevel,
          goldLevel: goldLevel,
          weaponLevel: weaponLevel,
          rocketLevel: level,
        );
      default:
        return this;
    }
  }
}

/// A 9-slice frame drawn from an asset whose pixels are at reference scale:
/// the corners are scaled by [s] so they keep the reference proportions.
class _NineSlice extends StatelessWidget {
  final String asset;
  final Size imageSize;
  final Rect centerSlice;
  final double s;
  final EdgeInsetsGeometry? margin;
  final EdgeInsetsGeometry? padding;
  final Widget child;

  const _NineSlice({
    required this.asset,
    required this.imageSize,
    required this.centerSlice,
    required this.s,
    required this.child,
    this.margin,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final minW = imageSize.width - centerSlice.width;
    final minH = imageSize.height - centerSlice.height;
    Widget content = Stack(
      children: [
        Positioned.fill(
          child: LayoutBuilder(
            builder: (context, box) {
              final w = box.maxWidth / s;
              final h = box.maxHeight / s;
              // While the sheet is collapsing the box can be smaller than
              // the frame's corners; skip the frame then.
              if (w < minW || h < minH) return const SizedBox.shrink();
              return OverflowBox(
                alignment: Alignment.topLeft,
                minWidth: 0,
                minHeight: 0,
                maxWidth: w,
                maxHeight: h,
                child: Transform.scale(
                  scale: s,
                  alignment: Alignment.topLeft,
                  child: Image.asset(
                    asset,
                    width: w,
                    height: h,
                    centerSlice: centerSlice,
                    fit: BoxFit.fill,
                  ),
                ),
              );
            },
          ),
        ),
        Padding(padding: padding ?? EdgeInsets.zero, child: child),
      ],
    );
    if (margin != null) content = Padding(padding: margin!, child: content);
    return content;
  }
}

/// An image asset that acts as a button, with a small press-down scale.
class _PressableImage extends StatefulWidget {
  final String asset;
  final double width;
  final VoidCallback onTap;

  const _PressableImage({
    required this.asset,
    required this.width,
    required this.onTap,
  });

  @override
  State<_PressableImage> createState() => _PressableImageState();
}

class _PressableImageState extends State<_PressableImage> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? 0.92 : 1.0,
        duration: const Duration(milliseconds: 90),
        child: Image.asset(widget.asset, width: widget.width),
      ),
    );
  }
}

/// Green "Aktif Pod" pill. For a pod that is not active it reads
/// "Aktif Yap" and makes the pod active when tapped.
class _ActiveBadge extends StatelessWidget {
  final bool active;
  final double s;
  final VoidCallback? onTap;

  const _ActiveBadge({required this.active, required this.s, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Opacity(
        opacity: active ? 1 : 0.92,
        child: SizedBox(
          width: 200 * s,
          height: 64 * s,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: Image.asset(
                  '${_PodFleetAssets.dir}/bos_aktif_etiketi.png',
                  fit: BoxFit.fill,
                ),
              ),
              Text(
                active ? 'Aktif Pod' : 'Aktif Yap',
                style: TextStyle(
                  color: const Color(0xFFDDFFE6),
                  fontSize: 30 * s,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Stat card laid out in the asset's own pixel space (256x150) and scaled
/// to the available width.
class _FleetStatCard extends StatelessWidget {
  final String icon;
  final String label;
  final int value;
  final int maxValue;

  const _FleetStatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.maxValue,
  });

  @override
  Widget build(BuildContext context) {
    final fraction = maxValue == 0 ? 0.0 : (value / maxValue).clamp(0.0, 1.0);
    return AspectRatio(
      aspectRatio: 256 / 150,
      child: FittedBox(
        fit: BoxFit.contain,
        child: SizedBox(
          width: 256,
          height: 150,
          child: Stack(
            children: [
              Positioned.fill(
                child: Image.asset(
                  '${_PodFleetAssets.dir}/bos_istatistik_karti.png',
                  fit: BoxFit.fill,
                ),
              ),
              Positioned(
                left: 14,
                top: 38,
                child: Image.asset(icon, width: 72, height: 73),
              ),
              Positioned(
                left: 100,
                right: 20,
                top: 22,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _NeonBar(fraction: fraction, height: 16),
                    const SizedBox(height: 10),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '$value / $maxValue',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                        ),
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

/// Progress bar drawn from the bar_zemin / bar_dolgu assets.
class _NeonBar extends StatelessWidget {
  final double fraction;
  final double height;

  const _NeonBar({required this.fraction, required this.height});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth;
          final fill = fraction <= 0 ? 0.0 : (w * fraction).clamp(height, w);
          return Stack(
            children: [
              Positioned.fill(
                child: Image.asset(
                  '${_PodFleetAssets.dir}/bar_zemin.png',
                  fit: BoxFit.fill,
                ),
              ),
              if (fill > 0)
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: fill,
                  child: Image.asset(
                    '${_PodFleetAssets.dir}/bar_dolgu.png',
                    fit: BoxFit.fill,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _UpgradeCard extends StatelessWidget {
  final String icon;
  final String title;
  final String subtitle;
  final int level;
  final int cost;
  final int? maxLevel;
  final double s;
  final VoidCallback onTap;

  const _UpgradeCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.level,
    required this.cost,
    required this.maxLevel,
    required this.s,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isMaxed = maxLevel != null && level >= maxLevel!;

    return _NineSlice(
      asset: '${_PodFleetAssets.dir}/bos_istatistik_karti.png',
      imageSize: const Size(256, 150),
      centerSlice: const Rect.fromLTRB(40, 40, 216, 110),
      s: s,
      padding: EdgeInsets.fromLTRB(18 * s, 18 * s, 22 * s, 18 * s),
      child: Row(
        children: [
          Image.asset(icon, width: 84 * s, height: 85 * s),
          SizedBox(width: 18 * s),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$title  ·  Seviye $level${isMaxed ? ' (MAX)' : ''}',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28 * s,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 6 * s),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontSize: 24 * s,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 14 * s),
          _UpgradeButton(cost: cost, maxed: isMaxed, s: s, onTap: onTap),
        ],
      ),
    );
  }
}

class _UpgradeButton extends StatelessWidget {
  final int cost;
  final bool maxed;
  final double s;
  final VoidCallback onTap;

  const _UpgradeButton({
    required this.cost,
    required this.maxed,
    required this.s,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: maxed ? null : onTap,
      child: Container(
        constraints: BoxConstraints(minWidth: 150 * s),
        height: 66 * s,
        padding: EdgeInsets.symmetric(horizontal: 18 * s),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(99),
          gradient: maxed
              ? null
              : const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF1E6FA8), Color(0xFF0B3A63)],
                ),
          color: maxed ? Colors.white.withValues(alpha: 0.06) : null,
          border: Border.all(
            color: const Color(0xFF39D2FF).withValues(alpha: maxed ? 0.2 : 0.7),
            width: 1.2,
          ),
          boxShadow: maxed
              ? null
              : [
                  BoxShadow(
                    color: const Color(0xFF39D2FF).withValues(alpha: 0.28),
                    blurRadius: 14 * s,
                  ),
                ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: maxed
              ? [
                  Text(
                    'MAX',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.6),
                      fontSize: 26 * s,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ]
              : [
                  Image.asset(
                    '${_PodFleetAssets.dir}/jeton.png',
                    width: 36 * s,
                    height: 37 * s,
                  ),
                  SizedBox(width: 8 * s),
                  Text(
                    '$cost',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 28 * s,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
        ),
      ),
    );
  }
}

class _CoinPill extends StatelessWidget {
  final double amount;
  final double s;

  const _CoinPill({required this.amount, required this.s});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(10 * s, 8 * s, 20 * s, 8 * s),
      decoration: BoxDecoration(
        color: const Color(0xFF061A2C).withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(
          color: const Color(0xFF39D2FF).withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            '${_PodFleetAssets.dir}/jeton.png',
            width: 40 * s,
            height: 41 * s,
          ),
          SizedBox(width: 10 * s),
          Text(
            _formatCompactNumber(amount),
            style: TextStyle(
              color: const Color(0xFFFFD166),
              fontSize: 28 * s,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

/// Gold price pill shown under a locked pod.
class _PriceButton extends StatelessWidget {
  final String label;
  final double s;
  final VoidCallback onTap;

  const _PriceButton({required this.label, required this.s, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.fromLTRB(16 * s, 12 * s, 30 * s, 12 * s),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(99),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF3A2A06), Color(0xFF1E1402)],
          ),
          border: Border.all(
            color: const Color(0xFFFFD34D).withValues(alpha: 0.75),
            width: 1.4,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFFFC233).withValues(alpha: 0.3),
              blurRadius: 18 * s,
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              '${_PodFleetAssets.dir}/jeton.png',
              width: 48 * s,
              height: 49 * s,
            ),
            SizedBox(width: 12 * s),
            Text(
              label,
              style: TextStyle(
                color: const Color(0xFFFFD34D),
                fontSize: 36 * s,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Detayları görmek için dokun" hint with a bobbing arrow.
class _TapHint extends StatelessWidget {
  final Animation<double> controller;
  final double s;

  const _TapHint({required this.controller, required this.s});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final t = controller.value;
        final fade = ((t - 0.5).abs() * 2).clamp(0.0, 1.0);
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Transform.translate(
              offset: Offset(0, (2 - t * 4) * s * 2),
              child: Icon(
                Icons.keyboard_arrow_up_rounded,
                color: const Color(0xFF7FE6FF).withValues(alpha: fade * 0.8),
                size: 54 * s,
              ),
            ),
            Text(
              'Detayları görmek için dokun',
              style: TextStyle(
                color: const Color(0xFF7FE6FF).withValues(alpha: 0.8),
                fontSize: 28 * s,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.3,
              ),
            ),
          ],
        );
      },
    );
  }
}

String _formatCompactNumber(num value) {
  final absoluteValue = value.abs();
  if (absoluteValue >= 1000000) {
    return '${(value / 1000000).toStringAsFixed(1)}M';
  }
  if (absoluteValue >= 1000) {
    return '${(value / 1000).toStringAsFixed(1)}K';
  }
  if (value is double) {
    return value.toStringAsFixed(0);
  }
  return value.toString();
}
