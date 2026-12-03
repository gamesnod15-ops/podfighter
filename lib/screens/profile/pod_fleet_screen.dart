import 'dart:ui';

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
          'Her pilota verilmis temel savas kabigi. Dengeli ve guvenilir.',
      stats: {'Atis': 60, 'Hiz': 60, 'Zirh': 60, 'Kontrol': 60},
      performance: 'Standart performans. Tum kosullarda istikrarli calisir.',
      price: 0,
    ),
    _FleetPod(
      skin: podSkinById('skinpod-warmachine'),
      subtitle: 'Supernova Assault Frame',
      description:
          'Agir govdeli, yuksek dayanimli ve saldiri odakli bir avci pod.',
      stats: {'Atis': 92, 'Hiz': 74, 'Zirh': 88, 'Kontrol': 69},
      performance:
          'Yakin ve orta mesafede agresif oyun icin uygun. Hasar hissi daha kuvvetli.',
      price: 20000,
    ),
    _FleetPod(
      skin: podSkinById('skinpod-retro'),
      subtitle: 'Supernova Hunter Core',
      description:
          'Dengeli avci profili. Manevra ve hasar arasinda temiz bir denge kurar.',
      stats: {'Atis': 80, 'Hiz': 86, 'Zirh': 70, 'Kontrol': 84},
      performance:
          'Uzun kosularda stabil ilerler, hataya daha cok alan birakir.',
      price: 30000,
    ),
    _FleetPod(
      skin: podSkinById('skinpod-p3roll'),
      subtitle: 'Supernova Interceptor',
      description:
          'Daha hafif ve daha seri bir pod. Kacis ve hizli ataklar icin tasarlandi.',
      stats: {'Atis': 76, 'Hiz': 95, 'Zirh': 61, 'Kontrol': 91},
      performance:
          'Yuksek ritimli oyunlarda reaksiyon kabiliyetini one cikarir.',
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
        content: Text('${pod.skin.name} artik aktif pod.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _unlockPod(_FleetPod pod) async {
    if (_coins < pod.price) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${pod.skin.name} icin ${pod.price} altin gerekiyor. ${(pod.price - _coins).toStringAsFixed(0)} altin eksik.',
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
        content: Text('${pod.skin.name} basariyla kilidi acildi!'),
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
          content: Text('Bu yukseltme icin yeterli jeton yok.'),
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

  @override
  Widget build(BuildContext context) {
    final selectedPod = _fleetPods[_currentIndex];
    final selectedUpgrades =
        _upgradeStates[selectedPod.skin.id] ?? const _PodUpgradeState();

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: Image.asset(
                'assets/images/menu-design/menu-bg-stars-2.jpg',
                fit: BoxFit.cover,
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    const Color(0xFF071120).withValues(alpha: 0.78),
                    const Color(0xFF08182F).withValues(alpha: 0.90),
                    const Color(0xFF03070F),
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
                  child: Row(
                    children: [
                      _HeaderBackButton(
                        onTap: () => Navigator.of(context).pop(),
                      ),
                      const Spacer(),
                      const Text(
                        'Pod Filosu',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned.fill(
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: RadialGradient(
                                center: const Alignment(0, -0.18),
                                radius: 0.7,
                                colors: [
                                  const Color(
                                    0xFF39D2FF,
                                  ).withValues(alpha: 0.22),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      PageView.builder(
                        controller: _pageController,
                        reverse: false,
                        itemCount: _fleetPods.length,
                        onPageChanged: (index) {
                          setState(() {
                            _currentIndex = index;
                            _detailsVisible = false;
                          });
                        },
                        itemBuilder: (context, index) {
                          final pod = _fleetPods[index];
                          final isSelected = index == _currentIndex;

                          return AnimatedScale(
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeOutCubic,
                            scale: isSelected ? 1.0 : 0.86,
                            child: GestureDetector(
                              onTap: () => setState(
                                () => _detailsVisible = !_detailsVisible,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  24,
                                  4,
                                  24,
                                  44,
                                ),
                                child: Column(
                                  children: [
                                    Expanded(
                                      flex: _detailsVisible ? 8 : 5,
                                      child: Center(
                                        child: Stack(
                                          alignment: Alignment.center,
                                          children: [
                                            // Pulse glow effect (only for selected pod)
                                            if (isSelected)
                                              AnimatedBuilder(
                                                animation: _pulseController,
                                                builder: (context, child) {
                                                  return Container(
                                                    width:
                                                        290 +
                                                        (30 *
                                                            _pulseController
                                                                .value),
                                                    height:
                                                        290 +
                                                        (30 *
                                                            _pulseController
                                                                .value),
                                                    decoration: BoxDecoration(
                                                      shape: BoxShape.circle,
                                                      boxShadow: [
                                                        BoxShadow(
                                                          color:
                                                              const Color(
                                                                0xFF39D2FF,
                                                              ).withValues(
                                                                alpha:
                                                                    (0.4 *
                                                                    (1 -
                                                                        _pulseController
                                                                            .value)),
                                                              ),
                                                          blurRadius: 72,
                                                          spreadRadius: 4,
                                                        ),
                                                      ],
                                                    ),
                                                  );
                                                },
                                              ),
                                            // Main glow container
                                            Container(
                                              width: 290,
                                              height: 290,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                boxShadow: [
                                                  BoxShadow(
                                                    color:
                                                        const Color(
                                                          0xFF39D2FF,
                                                        ).withValues(
                                                          alpha: isSelected
                                                              ? 0.28
                                                              : 0.12,
                                                        ),
                                                    blurRadius: 72,
                                                    spreadRadius: 4,
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Hero(
                                              tag: pod.skin.id,
                                              child: Image.asset(
                                                pod.skin.assetPath,
                                                fit: BoxFit.contain,
                                                height: isSelected
                                                    ? (_detailsVisible
                                                          ? 430
                                                          : 410)
                                                    : 340,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    if (!_detailsVisible) ...[
                                      Text(
                                        pod.skin.name,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 28,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        pod.subtitle,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: Colors.cyanAccent.withValues(
                                            alpha: 0.86,
                                          ),
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 16),
                                      // Show price button if pod is locked
                                      if (!_unlockedPods.contains(pod.skin.id))
                                        GestureDetector(
                                          onTap: () => _unlockPod(pod),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 18,
                                              vertical: 10,
                                            ),
                                            decoration: BoxDecoration(
                                              gradient: const LinearGradient(
                                                begin: Alignment.topLeft,
                                                end: Alignment.bottomRight,
                                                colors: [
                                                  Color(0xFF2A1A00),
                                                  Color(0xFF3D2400),
                                                ],
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(50),
                                              border: Border.all(
                                                color: const Color(
                                                  0xFFFFD700,
                                                ).withValues(alpha: 0.6),
                                                width: 1.5,
                                              ),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: const Color(
                                                    0xFFFFD700,
                                                  ).withValues(alpha: 0.3),
                                                  blurRadius: 14,
                                                  spreadRadius: 0,
                                                ),
                                                BoxShadow(
                                                  color: Colors.black
                                                      .withValues(alpha: 0.4),
                                                  blurRadius: 8,
                                                  offset: const Offset(0, 3),
                                                ),
                                              ],
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const Icon(
                                                  Icons.monetization_on_rounded,
                                                  color: Color(0xFFFFD700),
                                                  size: 20,
                                                ),
                                                const SizedBox(width: 8),
                                                Text(
                                                  _formatPrice(pod.price),
                                                  style: const TextStyle(
                                                    color: Color(0xFFFFD700),
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.w800,
                                                    letterSpacing: 0.5,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        )
                                      else ...[
                                        // Enhanced interactive hint with animation for unlocked pods
                                        Column(
                                          children: [
                                            AnimatedBuilder(
                                              animation: _pulseController,
                                              builder: (context, child) {
                                                final fadeIn =
                                                    ((_pulseController.value -
                                                                    0.5)
                                                                .abs() *
                                                            2)
                                                        .clamp(0.0, 1.0);
                                                return Column(
                                                  children: [
                                                    Transform.translate(
                                                      offset: Offset(
                                                        0,
                                                        2 -
                                                            (_pulseController
                                                                    .value *
                                                                4),
                                                      ),
                                                      child: Icon(
                                                        Icons
                                                            .keyboard_arrow_down_rounded,
                                                        color: Colors.cyanAccent
                                                            .withValues(
                                                              alpha:
                                                                  fadeIn * 0.8,
                                                            ),
                                                        size: 24,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 4),
                                                  ],
                                                );
                                              },
                                            ),
                                            Text(
                                              'Detaylari gormek icin dokun',
                                              style: TextStyle(
                                                color: Colors.cyanAccent
                                                    .withValues(alpha: 0.78),
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                                letterSpacing: 0.3,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                      if (_currentIndex > 0)
                        Positioned(
                          left: 6,
                          child: _FleetArrowButton(
                            icon: Icons.chevron_left_rounded,
                            onTap: _goLeft,
                          ),
                        ),
                      if (_currentIndex < _fleetPods.length - 1)
                        Positioned(
                          right: 6,
                          child: _FleetArrowButton(
                            icon: Icons.chevron_right_rounded,
                            onTap: _goRight,
                          ),
                        ),
                    ],
                  ),
                ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  height:
                      (_detailsVisible &&
                          _unlockedPods.contains(selectedPod.skin.id))
                      ? MediaQuery.of(context).size.height * 0.36
                      : 0,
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
                          child: Container(
                            margin: const EdgeInsets.fromLTRB(18, 0, 18, 18),
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(28),
                              color: const Color(
                                0xFF07111F,
                              ).withValues(alpha: 0.96),
                              border: Border.all(
                                color: Colors.cyanAccent.withValues(
                                  alpha: 0.22,
                                ),
                              ),
                            ),
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                maxHeight:
                                    MediaQuery.of(context).size.height * 0.52,
                              ),
                              child: SingleChildScrollView(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    // Close hint indicator
                                    Center(
                                      child: Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: 12,
                                        ),
                                        child: Icon(
                                          Icons.keyboard_arrow_up_rounded,
                                          color: Colors.cyanAccent.withValues(
                                            alpha: 0.5,
                                          ),
                                          size: 20,
                                        ),
                                      ),
                                    ),
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                selectedPod.skin.name,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 20,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                              const SizedBox(height: 6),
                                              Text(
                                                selectedPod.description,
                                                style: TextStyle(
                                                  color: Colors.white
                                                      .withValues(alpha: 0.78),
                                                  height: 1.4,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.end,
                                          children: [
                                            _CoinPill(amount: _coins),
                                            const SizedBox(height: 8),
                                            if (_activeSkinId ==
                                                selectedPod.skin.id)
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 10,
                                                      vertical: 6,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: const Color(
                                                    0xFF1DB954,
                                                  ).withValues(alpha: 0.18),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                        999,
                                                      ),
                                                ),
                                                child: const Text(
                                                  'Aktif Pod',
                                                  style: TextStyle(
                                                    color: Color(0xFF7CFFAB),
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 16),
                                    Wrap(
                                      spacing: 10,
                                      runSpacing: 10,
                                      children: [
                                        for (final entry in _upgradeMetrics(
                                          selectedUpgrades,
                                        ).entries)
                                          _FleetStatPill(
                                            label: entry.key,
                                            value: entry.value.$1,
                                            maxValue: entry.value.$2,
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 14),
                                    Text(
                                      selectedPod.performance,
                                      style: const TextStyle(
                                        color: Color(0xFF8DEBFF),
                                        height: 1.45,
                                      ),
                                    ),
                                    const SizedBox(height: 20),
                                    const Text(
                                      'Pod Yukseltmeleri',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    LayoutBuilder(
                                      builder: (context, constraints) {
                                        final wide = constraints.maxWidth > 520;
                                        final itemWidth = wide
                                            ? (constraints.maxWidth - 12) / 2
                                            : constraints.maxWidth;
                                        return Wrap(
                                          spacing: 12,
                                          runSpacing: 12,
                                          children: [
                                            SizedBox(
                                              width: itemWidth,
                                              child: _UpgradeCard(
                                                icon: Icons.route_rounded,
                                                title: 'Mesafe',
                                                subtitle: _speedSummary(
                                                  selectedUpgrades.speedLevel,
                                                ),
                                                level:
                                                    selectedUpgrades.speedLevel,
                                                cost: _upgradeCost(
                                                  'speed',
                                                  selectedUpgrades.speedLevel,
                                                ),
                                                maxLevel: _maxLevelFor('speed'),
                                                onTap: () =>
                                                    _upgradeSelectedPod(
                                                      'speed',
                                                    ),
                                              ),
                                            ),
                                            SizedBox(
                                              width: itemWidth,
                                              child: _UpgradeCard(
                                                icon: Icons.auto_awesome,
                                                title: 'Altin',
                                                subtitle: _goldSummary(
                                                  selectedUpgrades.goldLevel,
                                                ),
                                                level:
                                                    selectedUpgrades.goldLevel,
                                                cost: _upgradeCost(
                                                  'gold',
                                                  selectedUpgrades.goldLevel,
                                                ),
                                                maxLevel: _maxLevelFor('gold'),
                                                onTap: () =>
                                                    _upgradeSelectedPod('gold'),
                                              ),
                                            ),
                                            SizedBox(
                                              width: itemWidth,
                                              child: _UpgradeCard(
                                                icon: Icons.gps_fixed_rounded,
                                                title: 'Silah',
                                                subtitle: _weaponSummary(
                                                  selectedUpgrades.weaponLevel,
                                                ),
                                                level: selectedUpgrades
                                                    .weaponLevel,
                                                cost: _upgradeCost(
                                                  'weapon',
                                                  selectedUpgrades.weaponLevel,
                                                ),
                                                maxLevel: _maxLevelFor(
                                                  'weapon',
                                                ),
                                                onTap: () =>
                                                    _upgradeSelectedPod(
                                                      'weapon',
                                                    ),
                                              ),
                                            ),
                                            SizedBox(
                                              width: itemWidth,
                                              child: _UpgradeCard(
                                                icon:
                                                    Icons.rocket_launch_rounded,
                                                title: 'Roket',
                                                subtitle: _rocketSummary(
                                                  selectedUpgrades.rocketLevel,
                                                ),
                                                level: selectedUpgrades
                                                    .rocketLevel,
                                                cost: _upgradeCost(
                                                  'rocket',
                                                  selectedUpgrades.rocketLevel,
                                                ),
                                                maxLevel: _maxLevelFor(
                                                  'rocket',
                                                ),
                                                onTap: () =>
                                                    _upgradeSelectedPod(
                                                      'rocket',
                                                    ),
                                              ),
                                            ),
                                          ],
                                        );
                                      },
                                    ),
                                    const SizedBox(height: 18),
                                    SizedBox(
                                      width: double.infinity,
                                      child: FilledButton(
                                        onPressed: () =>
                                            _setActivePod(selectedPod),
                                        style: FilledButton.styleFrom(
                                          backgroundColor: const Color(
                                            0xFF39D2FF,
                                          ),
                                          foregroundColor: const Color(
                                            0xFF03101D,
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 15,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              18,
                                            ),
                                          ),
                                        ),
                                        child: Text(
                                          _activeSkinId == selectedPod.skin.id
                                              ? 'Secili Pod Hazir'
                                              : 'Bu Podu Aktif Yap',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                          ),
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

  String _speedSummary(int level) =>
      'Hedef mesafe ${DistanceGoalSystem.getGoalForLevel(level).toStringAsFixed(0)} km';
  String _goldSummary(int level) =>
      'Kazanc ${(1.0 + (level * 0.1)).toStringAsFixed(1)}x ile carpilir';
  String _weaponSummary(int level) => level == 0
      ? 'Silah sistemi kapali'
      : 'Ates hizi ve sureklilik seviye $level';
  String _rocketSummary(int level) => level == 0
      ? 'Roket sistemi kapali'
      : '20 sn roket, patlama gucu seviye $level';

  Map<String, (int, int)> _upgradeMetrics(_PodUpgradeState upgrades) {
    return {
      'Mesafe': (upgrades.speedLevel, _maxLevelFor('speed') ?? 200),
      'Altin': (upgrades.goldLevel, _maxLevelFor('gold') ?? 5),
      'Silah': (upgrades.weaponLevel, _maxLevelFor('weapon') ?? 10),
      'Roket': (upgrades.rocketLevel, _maxLevelFor('rocket') ?? 5),
    };
  }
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

class _HeaderBackButton extends StatelessWidget {
  final VoidCallback onTap;

  const _HeaderBackButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Image.asset(
          'assets/images/icons/back-row-ic.png',
          width: 36,
          height: 36,
        ),
      ),
    );
  }
}

class _FleetArrowButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _FleetArrowButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Ink(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.black.withValues(alpha: 0.36),
            border: Border.all(color: Colors.white12),
          ),
          child: Icon(icon, color: Colors.white),
        ),
      ),
    );
  }
}

class _FleetStatPill extends StatelessWidget {
  final String label;
  final int value;
  final int maxValue;

  const _FleetStatPill({
    required this.label,
    required this.value,
    required this.maxValue,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 100,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: Colors.white.withValues(alpha: 0.05),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF8DEBFF),
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              minHeight: 7,
              value: maxValue == 0 ? 0 : (value / maxValue).clamp(0.0, 1.0),
              backgroundColor: Colors.white10,
              valueColor: const AlwaysStoppedAnimation<Color>(
                Color(0xFF39D2FF),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '$value / $maxValue',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _UpgradeCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final int level;
  final int cost;
  final int? maxLevel;
  final VoidCallback onTap;

  const _UpgradeCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.level,
    required this.cost,
    required this.maxLevel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isMaxed = maxLevel != null && level >= maxLevel!;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: Colors.white.withValues(alpha: 0.05),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF39D2FF).withValues(alpha: 0.14),
                ),
                child: Icon(icon, color: const Color(0xFF8DEBFF), size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Seviye $level${isMaxed ? " / MAX" : ""}',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.58),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            subtitle,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.76),
              height: 1.35,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: isMaxed ? null : onTap,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF123A5F),
                foregroundColor: Colors.white,
                disabledBackgroundColor: Colors.white10,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              child: isMaxed
                  ? const Text(
                      'MAX',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Yükselt  ',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                        Image.asset(
                          'assets/images/coin.png',
                          width: 14,
                          height: 14,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          '$cost',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CoinPill extends StatelessWidget {
  final double amount;

  const _CoinPill({required this.amount});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset('assets/images/coin.png', width: 18, height: 18),
          const SizedBox(width: 6),
          Text(
            _formatCompactNumber(amount),
            style: const TextStyle(
              color: Color(0xFFFFD166),
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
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
