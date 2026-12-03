import 'package:pod_fighter/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pod_fighter/widgets/common/shiny_blue_container.dart';

class LevelOver extends StatefulWidget {
  final int earnedCoins;
  final int chestCoins;
  final double reachedKm;
  final VoidCallback onPlayAgain;
  final VoidCallback onMenu;
  final VoidCallback onFeedback;
  final VoidCallback? onWatchAd;
  final VoidCallback? onWatchChestAd;
  final bool isChestLoading;
  final bool isTripleLoading;

  const LevelOver({
    super.key,
    required this.earnedCoins,
    this.chestCoins = 0,
    required this.reachedKm,
    required this.onPlayAgain,
    required this.onMenu,
    required this.onFeedback,
    this.onWatchAd,
    this.onWatchChestAd,
    this.isChestLoading = false,
    this.isTripleLoading = false,
  });

  @override
  State<LevelOver> createState() => _LevelOverState();
}

class _LevelOverState extends State<LevelOver>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _chestAnim;
  late Animation<double> _earnedAnim;
  late Animation<double> _meterAnim;
  late Animation<double> _buttonsAnim;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    // Skoru kaydet (sadece ilk açılışta)
    _saveScoreToHistory();

    _chestAnim = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.25, curve: Curves.elasticOut),
    );
    _earnedAnim = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.25, 0.5, curve: Curves.easeOut),
    );
    _meterAnim = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.5, 0.75, curve: Curves.easeOut),
    );
    _buttonsAnim = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.75, 1.0, curve: Curves.easeOut),
    );

    // Start the staggered entrance
    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) _controller.forward();
    });
  }

  Future<void> _saveScoreToHistory() async {
    final score = (widget.reachedKm * 10).toInt() + widget.earnedCoins;
    // Tekrar tekrar eklenmesin diye (aynı skor birden fazla eklenmesin)
    final prefs = await SharedPreferences.getInstance();
    final scoreList = prefs.getStringList('scoreHistory') ?? [];
    final scoreStr = score.toString();
    if (scoreList.isEmpty || scoreList.last != scoreStr) {
      scoreList.add(scoreStr);
      await prefs.setStringList('scoreHistory', scoreList);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _buildChest() {
    return ScaleTransition(
      scale: _chestAnim,
      child: Column(
        children: [
          Center(
            child: Image.asset(
              'assets/images/level-assets/box.png',
              width: 120,
              errorBuilder: (_, __, ___) => const Icon(
                Icons.card_giftcard,
                color: Colors.yellow,
                size: 56,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.topCenter,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: ShinyBlueContainer(
                  width: 210,
                  height: 48,
                  borderRadius: BorderRadius.circular(8),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap:
                          (widget.onWatchChestAd != null &&
                              !widget.isChestLoading)
                          ? () => widget.onWatchChestAd!()
                          : null,
                      child: Center(
                        child: widget.isChestLoading
                            ? Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    AppLocalizations.of(context)!.ads_rewarding,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              )
                            : Text(
                                AppLocalizations.of(
                                  context,
                                )!.watch_and_earn_coin,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFF6B35), Color(0xFFFFD700)],
                    ),
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [
                      BoxShadow(
                        color: Color(0xFFFF6B35),
                        blurRadius: 6,
                        spreadRadius: 0,
                      ),
                    ],
                  ),
                  child: const Text(
                    'Reklam',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.5,
                      shadows: [
                        Shadow(
                          color: Colors.black45,
                          blurRadius: 3,
                          offset: Offset(0, 1),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEarnedRow() {
    return FadeTransition(
      opacity: _earnedAnim,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset('assets/images/coin.png', width: 40),
              SizedBox(width: 10),
              Text(
                '${widget.earnedCoins}',
                style: TextStyle(
                  color: const Color.fromARGB(243, 213, 255, 1),
                  fontWeight: FontWeight.bold,
                  fontSize: 40,
                ),
              ),
            ],
          ),

          if (widget.chestCoins > 0) ...[
            const SizedBox(height: 6),
            Text(
              '${AppLocalizations.of(context)!.chest_label} ${widget.chestCoins} ${AppLocalizations.of(context)!.coins}',
              style: TextStyle(
                color: const Color.fromARGB(243, 213, 255, 1),
                fontSize: 18,
              ),
            ),
          ],
          const SizedBox(height: 6),
          Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.topCenter,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: ShinyBlueContainer(
                  width: 180,
                  height: 44,
                  borderRadius: BorderRadius.circular(5),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(5),
                      onTap:
                          (widget.onWatchAd != null && !widget.isTripleLoading)
                          ? widget.onWatchAd
                          : null,
                      child: Center(
                        child: widget.isTripleLoading
                            ? Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Color.fromARGB(255, 255, 255, 255),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    AppLocalizations.of(context)!.processing,
                                    style: const TextStyle(
                                      color: Color.fromARGB(255, 255, 255, 255),
                                    ),
                                  ),
                                ],
                              )
                            : Text(
                                AppLocalizations.of(context)!.watch_ads_triple,
                                style: const TextStyle(
                                  color: Color.fromARGB(255, 255, 255, 255),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  letterSpacing: 1.1,
                                ),
                              ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFF6B35), Color(0xFFFFD700)],
                    ),
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [
                      BoxShadow(
                        color: Color(0xFFFF6B35),
                        blurRadius: 6,
                        spreadRadius: 0,
                      ),
                    ],
                  ),
                  child: const Text(
                    'Reklam',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.5,
                      shadows: [
                        Shadow(
                          color: Colors.black45,
                          blurRadius: 3,
                          offset: Offset(0, 1),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
        ],
      ),
    );
  }

  Widget _buildMeterRow() {
    return FadeTransition(
      opacity: _meterAnim,
      child: Column(
        children: [
          Text(
            AppLocalizations.of(context)!.your_meter_label,
            style: TextStyle(color: Colors.white70, fontSize: 14),
          ),
          const SizedBox(height: 6),
          Text(
            '${widget.reachedKm.toStringAsFixed(1)} ${AppLocalizations.of(context)!.km_label}',
            style: const TextStyle(
              color: Colors.cyanAccent,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildButtons() {
    return FadeTransition(
      opacity: _buttonsAnim,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ShinyBlueContainer(
            width: 56,
            height: 56,
            borderRadius: BorderRadius.circular(16),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: widget.onPlayAgain,
                child: const Center(
                  child: Icon(Icons.replay, color: Colors.white, size: 28),
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          ShinyBlueContainer(
            width: 56,
            height: 56,
            borderRadius: BorderRadius.circular(16),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: widget.onMenu,
                child: const Center(
                  child: Icon(Icons.home, color: Colors.white, size: 28),
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          ShinyBlueContainer(
            width: 56,
            height: 56,
            borderRadius: BorderRadius.circular(16),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: widget.onFeedback,
                child: const Center(
                  child: Icon(Icons.feedback, color: Colors.white, size: 28),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox.expand(
      child: Material(
        color: Colors.black.withValues(alpha: 0.7),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildEarnedRow(),
              const SizedBox(height: 16),
              _buildChest(),
              const SizedBox(height: 16),
              _buildMeterRow(),
              const SizedBox(height: 20),
              _buildButtons(),
            ],
          ),
        ),
      ),
    );
  }
}
