import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:pod_fighter/models/sector_model.dart';
import 'package:pod_fighter/services/storage_service.dart';

class SectorJourneyScreen extends StatefulWidget {
  const SectorJourneyScreen({super.key});

  @override
  State<SectorJourneyScreen> createState() => _SectorJourneyScreenState();
}

class _SectorJourneyScreenState extends State<SectorJourneyScreen>
    with TickerProviderStateMixin {
  late AnimationController _bgController;
  late AnimationController _pulseController;
  late AnimationController _fadeController;

  double _kumulatifKm = 0.0;
  List<int> _tamamlananlar = [];
  int _activeSectorIndex = 0;
  bool _loading = true;

  // Yıldız parçacıkları
  final List<_Star> _stars = [];
  final math.Random _rng = math.Random();

  @override
  void initState() {
    super.initState();
    _bgController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _generateStars();
    _loadData();
  }

  void _generateStars() {
    for (int i = 0; i < 120; i++) {
      _stars.add(
        _Star(
          x: _rng.nextDouble(),
          y: _rng.nextDouble(),
          size: _rng.nextDouble() * 2.2 + 0.5,
          opacity: _rng.nextDouble() * 0.6 + 0.2,
          blinkOffset: _rng.nextDouble() * math.pi * 2,
        ),
      );
    }
  }

  Future<void> _loadData() async {
    final km = await StorageService.getKumulatifMesafe();
    final tamamlanan = await StorageService.getTamamlananSektorler();
    setState(() {
      _kumulatifKm = km;
      _tamamlananlar = tamamlanan;
      _activeSectorIndex = getActiveSectorIndex(km);
      _loading = false;
    });
    _fadeController.forward();
  }

  @override
  void dispose() {
    _bgController.dispose();
    _pulseController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF05071A),
      body: Stack(
        children: [
          // Yıldız arka planı
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _bgController,
              builder: (context, _) {
                return CustomPaint(
                  painter: _StarFieldPainter(
                    stars: _stars,
                    time: _bgController.value * math.pi * 2,
                  ),
                );
              },
            ),
          ),

          // Nebula efekti
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _bgController,
              builder: (context, _) {
                final t = _bgController.value;
                return Container(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment(
                        math.sin(t * math.pi * 2) * 0.3,
                        math.cos(t * math.pi * 2) * 0.2 - 0.3,
                      ),
                      radius: 1.4,
                      colors: const [
                        Color(0x15304080),
                        Color(0x0A200040),
                        Colors.transparent,
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // Ana içerik
          SafeArea(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(color: Colors.cyanAccent),
                  )
                : FadeTransition(
                    opacity: _fadeController,
                    child: Column(
                      children: [
                        _buildHeader(),
                        Expanded(
                          child: Container(
                            margin: const EdgeInsets.fromLTRB(14, 4, 14, 14),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(24),
                              color: Colors.black.withValues(alpha: 0.18),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.08),
                              ),
                            ),
                            child: _buildJourneyMap(),
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.cyanAccent.withValues(alpha: 0.24),
                    ),
                  ),
                  child: Image.asset(
                    'assets/images/icons/back-row-ic.png',
                    width: 18,
                    height: 18,
                    color: Colors.cyanAccent,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'GALAKTİK YOLCULUK',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 2.5,
                      ),
                    ),
                    Text(
                      'Uzay kaçışı devam ediyor...',
                      style: TextStyle(
                        color: Colors.cyanAccent.withValues(alpha: 0.7),
                        fontSize: 11,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ],
                ),
              ),
              // Toplam km rozeti
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.cyan.shade900.withValues(alpha: 0.8),
                      Colors.blue.shade900.withValues(alpha: 0.8),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.cyanAccent.withValues(alpha: 0.4),
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      '${_kumulatifKm.toStringAsFixed(0)} km',
                      style: const TextStyle(
                        color: Colors.cyanAccent,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      'TOPLAM',
                      style: TextStyle(
                        color: Colors.cyan.withValues(alpha: 0.6),
                        fontSize: 9,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Genel ilerleme çubuğu
          _buildOverallProgress(),
        ],
      ),
    );
  }

  Widget _buildOverallProgress() {
    final maxKm = allSectors.last.targetKm;
    final progress = (_kumulatifKm / maxKm).clamp(0.0, 1.0);
    final completedCount = _tamamlananlar.length;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: Colors.white.withValues(alpha: 0.04),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '$completedCount / ${allSectors.length} Sektör Tamamlandı',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.6),
                fontSize: 11,
                letterSpacing: 0.5,
              ),
            ),
            Text(
              '${(progress * 100).toStringAsFixed(1)}%',
              style: const TextStyle(
                color: Colors.cyanAccent,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: Container(
            height: 8,
            color: Colors.white.withValues(alpha: 0.08),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: progress,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.cyanAccent, Colors.blue.shade400],
                  ),
                ),
              ),
            ),
          ),
        ),
        ],
      ),
    );
  }

  Widget _buildJourneyMap() {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      itemCount: allSectors.length,
      itemBuilder: (context, i) {
        final sector = allSectors[i];
        final isCompleted = _tamamlananlar.contains(i);
        final isActive = i == _activeSectorIndex && !isCompleted;
        final isLocked = !isCompleted && !isActive;

        return _buildSectorNode(
          sector: sector,
          isCompleted: isCompleted,
          isActive: isActive,
          isLocked: isLocked,
          isLast: i == allSectors.length - 1,
        );
      },
    );
  }

  Widget _buildSectorNode({
    required SectorDefinition sector,
    required bool isCompleted,
    required bool isActive,
    required bool isLocked,
    required bool isLast,
  }) {
    final Color nodeColor = isCompleted
        ? Colors.cyanAccent
        : isActive
        ? Colors.amber
        : Colors.white.withValues(alpha: 0.2);

    final Color borderColor = isCompleted
        ? Colors.cyanAccent.withValues(alpha: 0.7)
        : isActive
        ? Colors.amber.withValues(alpha: 0.7)
        : Colors.white.withValues(alpha: 0.1);

    final Color textColor = isCompleted
        ? Colors.cyanAccent
        : isActive
        ? Colors.amber
        : Colors.white.withValues(alpha: 0.35);

    return GestureDetector(
      onTap: () {
        if (!isLocked) _showSectorDetail(sector, isCompleted, isActive);
      },
      child: Column(
        children: [
          // Ön bağlantı çizgisi (ilk hariç)
          if (sector.index > 0)
            Container(
              width: 2,
              height: 20,
              color: isCompleted || isActive
                  ? Colors.cyanAccent.withValues(alpha: 0.4)
                  : Colors.white.withValues(alpha: 0.08),
            ),

          // Kart
          AnimatedBuilder(
            animation: _pulseController,
            builder: (context, child) {
              final pulse = isActive ? 0.5 + _pulseController.value * 0.5 : 1.0;
              return Container(
                margin: const EdgeInsets.symmetric(vertical: 2),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: borderColor,
                    width: isActive ? 1.5 * pulse : 1.0,
                  ),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: isCompleted
                        ? [const Color(0xFF0A2A3A), const Color(0xFF052030)]
                        : isActive
                        ? [const Color(0xFF2A1E00), const Color(0xFF1A1200)]
                        : [const Color(0xFF0D0D1A), const Color(0xFF080810)],
                  ),
                  boxShadow: isActive
                      ? [
                          BoxShadow(
                            color: Colors.amber.withValues(alpha: 0.15 * pulse),
                            blurRadius: 20,
                            spreadRadius: 2,
                          ),
                        ]
                      : isCompleted
                      ? [
                          BoxShadow(
                            color: Colors.cyanAccent.withValues(alpha: 0.08),
                            blurRadius: 12,
                          ),
                        ]
                      : [],
                ),
                child: child,
              );
            },
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  // Sol: sayı + ikon
                  _buildNodeIcon(
                    sector: sector,
                    isCompleted: isCompleted,
                    isActive: isActive,
                    nodeColor: nodeColor,
                  ),
                  const SizedBox(width: 16),
                  // Orta: bilgi
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'SEKTÖR ${sector.index + 1}',
                              style: TextStyle(
                                color: textColor.withValues(alpha: 0.6),
                                fontSize: 9,
                                letterSpacing: 2,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (isCompleted) ...[
                              const SizedBox(width: 8),
                              Icon(
                                Icons.check_circle,
                                color: Colors.cyanAccent,
                                size: 13,
                              ),
                            ],
                            if (isActive) ...[
                              const SizedBox(width: 8),
                              Icon(
                                Icons.rocket_launch,
                                color: Colors.amber,
                                size: 13,
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          sector.name,
                          style: TextStyle(
                            color: textColor,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          sector.constellationName,
                          style: TextStyle(
                            color: textColor.withValues(alpha: 0.6),
                            fontSize: 11,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                        if (isActive) ...[
                          const SizedBox(height: 8),
                          _buildActiveProgress(sector),
                        ],
                        if (isLocked) ...[
                          const SizedBox(height: 4),
                          Text(
                            '${sector.targetKm.toStringAsFixed(0)} km gerekli',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.25),
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Sağ: ödül / kilit
                  _buildRightBadge(
                    sector: sector,
                    isCompleted: isCompleted,
                    isActive: isActive,
                    isLocked: isLocked,
                    textColor: textColor,
                  ),
                ],
              ),
            ),
          ),

          // Son sektörden sonra bitiş işaretçisi
          if (isLast && isCompleted)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: AnimatedBuilder(
                animation: _pulseController,
                builder: (context, _) {
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.amber.withValues(
                            alpha: 0.8 + _pulseController.value * 0.2,
                          ),
                          Colors.orange.withValues(alpha: 0.8),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.amber.withValues(
                            alpha: 0.3 + _pulseController.value * 0.3,
                          ),
                          blurRadius: 20,
                        ),
                      ],
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.star, color: Colors.white, size: 18),
                        SizedBox(width: 8),
                        Text(
                          'KAÇIŞ TAMAMLANDI!',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 2,
                            fontSize: 13,
                          ),
                        ),
                        SizedBox(width: 8),
                        Icon(Icons.star, color: Colors.white, size: 18),
                      ],
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildNodeIcon({
    required SectorDefinition sector,
    required bool isCompleted,
    required bool isActive,
    required Color nodeColor,
  }) {
    final icons = [
      Icons.explore, // Orion
      Icons.pets, // Büyük Ayı
      Icons.auto_awesome, // Cassiopeia
      Icons.bug_report, // Akrep
      Icons.flight_takeoff, // Kartal
      Icons.arrow_upward, // Yay
    ];

    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, _) {
        final scale = isActive ? 1.0 + _pulseController.value * 0.08 : 1.0;
        return Transform.scale(
          scale: scale,
          child: Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: isCompleted
                  ? LinearGradient(
                      colors: [Colors.cyan.shade700, Colors.blue.shade800],
                    )
                  : isActive
                  ? LinearGradient(
                      colors: [Colors.amber.shade700, Colors.orange.shade800],
                    )
                  : null,
              color: isCompleted || isActive
                  ? null
                  : Colors.white.withValues(alpha: 0.05),
              border: Border.all(color: nodeColor, width: 1.5),
              boxShadow: isActive
                  ? [
                      BoxShadow(
                        color: Colors.amber.withValues(
                          alpha: 0.4 * _pulseController.value,
                        ),
                        blurRadius: 16,
                      ),
                    ]
                  : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  isCompleted
                      ? Icons.check
                      : icons[sector.index % icons.length],
                  color: isCompleted || isActive
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.2),
                  size: 20,
                ),
                Text(
                  '${sector.index + 1}',
                  style: TextStyle(
                    color: isCompleted || isActive
                        ? Colors.white
                        : Colors.white.withValues(alpha: 0.2),
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildActiveProgress(SectorDefinition sector) {
    final progress = getSectorProgress(_kumulatifKm, sector.index);
    final remaining = sector.targetKm - _kumulatifKm;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '${_kumulatifKm.toStringAsFixed(0)} / ${sector.targetKm.toStringAsFixed(0)} km',
              style: TextStyle(
                color: Colors.amber.withValues(alpha: 0.8),
                fontSize: 10,
              ),
            ),
            Text(
              '${remaining.toStringAsFixed(0)} km kaldı',
              style: TextStyle(
                color: Colors.amber.withValues(alpha: 0.6),
                fontSize: 10,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: Container(
            height: 5,
            color: Colors.amber.withValues(alpha: 0.1),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: progress,
              child: AnimatedBuilder(
                animation: _pulseController,
                builder: (context, _) {
                  return Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.amber,
                          Colors.orange.withValues(
                            alpha: 0.7 + _pulseController.value * 0.3,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRightBadge({
    required SectorDefinition sector,
    required bool isCompleted,
    required bool isActive,
    required bool isLocked,
    required Color textColor,
  }) {
    if (isLocked) {
      return Icon(
        Icons.lock_outline,
        color: Colors.white.withValues(alpha: 0.15),
        size: 22,
      );
    }

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 88),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (sector.givesRareSkinCard)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.purple.shade700, Colors.pink.shade700],
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'NADİR',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 8,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
            ),
          const SizedBox(height: 4),
          Text(
            sector.rewardDescription,
            textAlign: TextAlign.end,
            softWrap: true,
            maxLines: 3,
            style: TextStyle(
              color: isCompleted
                  ? Colors.cyanAccent.withValues(alpha: 0.7)
                  : textColor.withValues(alpha: 0.7),
              fontSize: 10,
              height: 1.4,
            ),
          ),
          if (!isCompleted && !isLocked) ...[
            const SizedBox(height: 4),
            Icon(
              Icons.chevron_right,
              color: Colors.amber.withValues(alpha: 0.5),
              size: 18,
            ),
          ],
          if (isCompleted) ...[
            const SizedBox(height: 4),
            Icon(
              Icons.info_outline,
              color: Colors.cyanAccent.withValues(alpha: 0.5),
              size: 18,
            ),
          ],
        ],
      ),
    );
  }

  void _showSectorDetail(
    SectorDefinition sector,
    bool isCompleted,
    bool isActive,
  ) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isCompleted
                  ? [const Color(0xFF062030), const Color(0xFF031525)]
                  : [const Color(0xFF1A1200), const Color(0xFF0D0800)],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isCompleted
                  ? Colors.cyanAccent.withValues(alpha: 0.4)
                  : Colors.amber.withValues(alpha: 0.4),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: isCompleted
                    ? Colors.cyanAccent.withValues(alpha: 0.15)
                    : Colors.amber.withValues(alpha: 0.15),
                blurRadius: 30,
                spreadRadius: 5,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Başlık
              Container(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: isCompleted
                          ? Colors.cyanAccent.withValues(alpha: 0.2)
                          : Colors.amber.withValues(alpha: 0.2),
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'SEKTÖR ${sector.index + 1} — ${sector.constellationName.toUpperCase()}',
                            style: TextStyle(
                              color: isCompleted
                                  ? Colors.cyanAccent
                                  : Colors.amber,
                              fontSize: 10,
                              letterSpacing: 2,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            sector.name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.of(ctx).pop(),
                      child: Icon(
                        Icons.close,
                        color: Colors.white.withValues(alpha: 0.5),
                        size: 20,
                      ),
                    ),
                  ],
                ),
              ),

              // İçerik
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Lore
                    _detailLabel('UZAY GÜNLÜĞÜ', isCompleted),
                    const SizedBox(height: 8),
                    Text(
                      sector.lore,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.8),
                        fontSize: 13,
                        height: 1.5,
                        fontStyle: FontStyle.italic,
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Mesafe hedefi
                    _detailLabel('MESAFE HEDEFİ', isCompleted),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          Icons.route,
                          color: isCompleted ? Colors.cyanAccent : Colors.amber,
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${sector.targetKm.toStringAsFixed(0)} km toplam',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // Ödül
                    _detailLabel('ÖDÜL', isCompleted),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isCompleted
                            ? Colors.cyanAccent.withValues(alpha: 0.08)
                            : Colors.amber.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isCompleted
                              ? Colors.cyanAccent.withValues(alpha: 0.2)
                              : Colors.amber.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.monetization_on,
                            color: isCompleted
                                ? Colors.cyanAccent
                                : Colors.amber,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            sector.rewardDescription,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Story fragment (sadece tamamlananlar için)
                    if (isCompleted) ...[
                      const SizedBox(height: 16),
                      _detailLabel('POD GÜNLÜKLERİ', isCompleted),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.cyanAccent.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: Colors.cyanAccent.withValues(alpha: 0.15),
                          ),
                        ),
                        child: Text(
                          '"${sector.storyFragment}"',
                          style: TextStyle(
                            color: Colors.cyan.shade100,
                            fontSize: 12,
                            height: 1.6,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailLabel(String label, bool isCompleted) {
    return Text(
      label,
      style: TextStyle(
        color: isCompleted
            ? Colors.cyanAccent.withValues(alpha: 0.6)
            : Colors.amber.withValues(alpha: 0.6),
        fontSize: 9,
        letterSpacing: 2,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Yıldız Parçacığı
// ─────────────────────────────────────────────
class _Star {
  final double x;
  final double y;
  final double size;
  final double opacity;
  final double blinkOffset;

  const _Star({
    required this.x,
    required this.y,
    required this.size,
    required this.opacity,
    required this.blinkOffset,
  });
}

class _StarFieldPainter extends CustomPainter {
  final List<_Star> stars;
  final double time;

  const _StarFieldPainter({required this.stars, required this.time});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    for (final star in stars) {
      final blink = (math.sin(time + star.blinkOffset) * 0.3 + 0.7).clamp(
        0.0,
        1.0,
      );
      paint.color = Colors.white.withValues(alpha: star.opacity * blink);
      canvas.drawCircle(
        Offset(star.x * size.width, star.y * size.height),
        star.size,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_StarFieldPainter old) => old.time != time;
}
