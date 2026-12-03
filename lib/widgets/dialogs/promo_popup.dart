import 'dart:math';
import 'package:flutter/material.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:pod_fighter/models/game_models.dart';
import 'package:pod_fighter/services/monetization/iap_service.dart';
import 'package:pod_fighter/services/storage_service.dart';
import 'package:pod_fighter/widgets/hud/layer/chest_shop_section.dart';

// ────────────────────────────────────────────────────────────
// Public API
// ────────────────────────────────────────────────────────────

/// Shows one of 3 random promo popups when user returns to menu from any screen.
Future<void> showRandomPromoPopup({
  required BuildContext context,
  required SpaceCoinSystem coinSystem,
  required VoidCallback onRefresh,
  required int dailyAdRemaining,
  required Future<void> Function() onWatchAdChain,
}) async {
  if (!context.mounted) return;

  final which = Random().nextInt(3);

  switch (which) {
    case 0:
      // Ad chain promo — returns true if user wants to watch
      final watch = await showDialog<bool>(
        context: context,
        barrierDismissible: true,
        builder: (ctx) => _AdChainPromoDialog(
          remainingAds: dailyAdRemaining,
          onClose: () => Navigator.of(ctx).pop(false),
          onWatchNow: () => Navigator.of(ctx).pop(true),
        ),
      );
      if (watch == true && context.mounted) {
        await onWatchAdChain();
      }
      break;

    case 1:
      // Coin shop promo — inline IAP purchases
      await showDialog<void>(
        context: context,
        barrierDismissible: true,
        builder: (ctx) => _CoinShopPromoDialog(
          coinSystem: coinSystem,
          onPurchase: onRefresh,
          onClose: () => Navigator.of(ctx).pop(),
        ),
      );
      break;

    default:
      // Chest shop promo — embeds ChestShopSection
      await showDialog<void>(
        context: context,
        barrierDismissible: true,
        builder: (ctx) => _ChestPromoDialog(
          coinSystem: coinSystem,
          onCoinsChanged: onRefresh,
          onClose: () => Navigator.of(ctx).pop(),
        ),
      );
      break;
  }
}

// ────────────────────────────────────────────────────────────
// Shared helpers
// ────────────────────────────────────────────────────────────

BoxDecoration _promoDialogDecoration({
  required List<Color> gradientColors,
  required Color glowColor,
}) => BoxDecoration(
  borderRadius: BorderRadius.circular(24),
  gradient: LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: gradientColors,
  ),
  border: Border.all(color: glowColor.withValues(alpha: 0.45), width: 1.6),
  boxShadow: [
    BoxShadow(
      color: glowColor.withValues(alpha: 0.22),
      blurRadius: 36,
      spreadRadius: 2,
    ),
  ],
);

Widget _promoCloseButton(VoidCallback onClose) => GestureDetector(
  onTap: onClose,
  child: Container(
    padding: const EdgeInsets.all(7),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.12),
      shape: BoxShape.circle,
      border: Border.all(color: Colors.white24),
    ),
    child: const Icon(Icons.close, color: Colors.white60, size: 16),
  ),
);

// ────────────────────────────────────────────────────────────
// 1) AD CHAIN PROMO DIALOG
// ────────────────────────────────────────────────────────────

class _StepInfo {
  final int step;
  final String title;
  final String reward;
  final IconData icon;
  final Color color;

  const _StepInfo({
    required this.step,
    required this.title,
    required this.reward,
    required this.icon,
    required this.color,
  });
}

const _adChainSteps = [
  _StepInfo(
    step: 5,
    title: 'Scout Cache',
    reward: '+150 Jeton',
    icon: Icons.monetization_on,
    color: Color(0xFF39D2FF),
  ),
  _StepInfo(
    step: 4,
    title: 'Booster Crate',
    reward: '+250 Jeton',
    icon: Icons.savings,
    color: Color(0xFF5BF0A5),
  ),
  _StepInfo(
    step: 3,
    title: 'Card Signal',
    reward: '1 Skin Kartı',
    icon: Icons.style,
    color: Color(0xFFFFD166),
  ),
  _StepInfo(
    step: 2,
    title: 'Deep Vault',
    reward: '+400 Jeton',
    icon: Icons.workspace_premium,
    color: Color(0xFFFF8A5B),
  ),
  _StepInfo(
    step: 1,
    title: 'Final Relay',
    reward: '+700 Jeton + Skin',
    icon: Icons.auto_awesome,
    color: Color(0xFFFF5FD2),
  ),
];

class _AdChainPromoDialog extends StatelessWidget {
  final int remainingAds;
  final VoidCallback onClose;
  final VoidCallback onWatchNow;

  const _AdChainPromoDialog({
    required this.remainingAds,
    required this.onClose,
    required this.onWatchNow,
  });

  bool _isCompleted(int s) => remainingAds < s;
  bool _isCurrent(int s) => remainingAds == s;
  bool _isLocked(int s) => remainingAds > s;

  @override
  Widget build(BuildContext context) {
    final completed = 5 - remainingAds;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 44),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.82,
        ),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
        decoration: _promoDialogDecoration(
          gradientColors: [
            Colors.cyanAccent.withValues(alpha: 0.10),
            const Color(0xFF0B1530),
            const Color(0xFF160A32),
          ],
          glowColor: Colors.cyanAccent,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [
                        Colors.cyanAccent.withValues(alpha: 0.9),
                        Colors.blueAccent.withValues(alpha: 0.7),
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.cyanAccent.withValues(alpha: 0.4),
                        blurRadius: 12,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.rocket_launch,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Günlük Ödül Zinciri',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.2,
                        ),
                      ),
                      Text(
                        '$completed / 5 adım tamamlandı',
                        style: TextStyle(
                          color: Colors.cyanAccent.withValues(alpha: 0.85),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                _promoCloseButton(onClose),
              ],
            ),

            const SizedBox(height: 8),
            Text(
              'Her reklamda farklı ödül kazanırsın. Son adımda mega ödül var!',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.68),
                fontSize: 12,
                height: 1.4,
              ),
            ),

            const SizedBox(height: 10),

            // Progress bar
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: completed / 5,
                backgroundColor: Colors.white12,
                valueColor: const AlwaysStoppedAnimation(Colors.cyanAccent),
                minHeight: 5,
              ),
            ),

            const SizedBox(height: 14),

            // Step rows
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    for (final s in _adChainSteps) ...[
                      _buildStepRow(s),
                      const SizedBox(height: 7),
                    ],
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // CTA
            if (remainingAds > 0)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: onWatchNow,
                  icon: const Icon(Icons.play_circle_filled, size: 20),
                  label: const Text(
                    'İzle & Kazan!',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.5,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.cyan.shade600,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 6,
                    shadowColor: Colors.cyanAccent.withValues(alpha: 0.5),
                  ),
                ),
              )
            else
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  color: Colors.white10,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Colors.greenAccent.withValues(alpha: 0.3),
                  ),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.check_circle,
                      color: Colors.greenAccent,
                      size: 20,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Bugünlük tamamlandı! Yarın tekrar gel.',
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepRow(_StepInfo s) {
    final completed = _isCompleted(s.step);
    final current = _isCurrent(s.step);
    final locked = _isLocked(s.step);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: completed
            ? Colors.greenAccent.withValues(alpha: 0.07)
            : current
            ? s.color.withValues(alpha: 0.11)
            : Colors.black.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: completed
              ? Colors.greenAccent.withValues(alpha: 0.45)
              : current
              ? s.color.withValues(alpha: 0.65)
              : Colors.white12,
          width: current ? 1.4 : 0.8,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: completed
                  ? Colors.greenAccent.withValues(alpha: 0.18)
                  : current
                  ? s.color.withValues(alpha: 0.22)
                  : Colors.white.withValues(alpha: 0.05),
              border: Border.all(
                color: completed
                    ? Colors.greenAccent
                    : current
                    ? s.color
                    : Colors.white24,
                width: 1.5,
              ),
              boxShadow: current
                  ? [
                      BoxShadow(
                        color: s.color.withValues(alpha: 0.35),
                        blurRadius: 10,
                      ),
                    ]
                  : null,
            ),
            child: Icon(
              completed
                  ? Icons.check
                  : locked
                  ? Icons.lock_outline
                  : s.icon,
              color: completed
                  ? Colors.greenAccent
                  : current
                  ? s.color
                  : Colors.white38,
              size: 18,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.title,
                  style: TextStyle(
                    color: locked ? Colors.white38 : Colors.white,
                    fontSize: 13,
                    fontWeight: current ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
                Text(
                  s.reward,
                  style: TextStyle(
                    color: locked ? Colors.white24 : s.color,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          if (current)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    s.color.withValues(alpha: 0.25),
                    s.color.withValues(alpha: 0.12),
                  ],
                ),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: s.color.withValues(alpha: 0.7)),
              ),
              child: Text(
                'AKTİF',
                style: TextStyle(
                  color: s.color,
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          if (completed)
            const Icon(
              Icons.check_circle_rounded,
              color: Colors.greenAccent,
              size: 22,
            ),
        ],
      ),
    );
  }
}

// ────────────────────────────────────────────────────────────
// 2) COIN SHOP PROMO DIALOG
// ────────────────────────────────────────────────────────────

class _CoinPackage {
  final String productId;
  final int coins;
  final String fallbackPrice;
  final String emoji;
  final bool isHotDeal;
  final String label;

  const _CoinPackage({
    required this.productId,
    required this.coins,
    required this.fallbackPrice,
    required this.emoji,
    required this.label,
    this.isHotDeal = false,
  });
}

const _coinPackages = [
  _CoinPackage(
    productId: 'coins_1000',
    coins: 1000,
    fallbackPrice: '25 TRY',
    emoji: '🪙',
    label: '1,000',
  ),
  _CoinPackage(
    productId: 'coins_5000',
    coins: 5000,
    fallbackPrice: '100 TRY',
    emoji: '💰',
    label: '5,000',
  ),
  _CoinPackage(
    productId: 'coins_10000',
    coins: 10000,
    fallbackPrice: '130 TRY',
    emoji: '🏆',
    label: '10,000',
    isHotDeal: true,
  ),
  _CoinPackage(
    productId: 'coins_100000',
    coins: 100000,
    fallbackPrice: '1.100 TRY',
    emoji: '💎',
    label: '100K',
  ),
  _CoinPackage(
    productId: 'coins_1000000',
    coins: 1000000,
    fallbackPrice: '4.000 TRY',
    emoji: '🌌',
    label: '1M',
  ),
];

class _CoinShopPromoDialog extends StatefulWidget {
  final SpaceCoinSystem coinSystem;
  final VoidCallback onPurchase;
  final VoidCallback onClose;

  const _CoinShopPromoDialog({
    required this.coinSystem,
    required this.onPurchase,
    required this.onClose,
  });

  @override
  State<_CoinShopPromoDialog> createState() => _CoinShopPromoDialogState();
}

class _CoinShopPromoDialogState extends State<_CoinShopPromoDialog> {
  final IAPService _iapService = IAPService();
  bool _iapReady = false;
  bool _isPurchasing = false;

  @override
  void initState() {
    super.initState();
    _iapService.onPurchaseSuccess = _onPurchaseSuccess;
    _iapService.onPurchaseError = _onPurchaseError;
    _iapService.onPurchasePending = () {
      if (mounted) setState(() => _isPurchasing = true);
    };
    _iapService.initialize().then((_) {
      if (mounted) setState(() => _iapReady = true);
    });
  }

  @override
  void dispose() {
    _iapService.dispose();
    super.dispose();
  }

  void _onPurchaseSuccess(PurchaseDetails purchase) async {
    const coinsMap = {
      'coins_1000': 1000,
      'coins_5000': 5000,
      'coins_10000': 10000,
      'coins_100000': 100000,
      'coins_1000000': 1000000,
    };
    final coins = coinsMap[purchase.productID] ?? 0;
    if (coins > 0) {
      await StorageService.addSpaceCoins(coins.toDouble());
      widget.onPurchase();
    }
    if (mounted) setState(() => _isPurchasing = false);
  }

  void _onPurchaseError(String message) {
    if (mounted) {
      setState(() => _isPurchasing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Satın alma başarısız: $message'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _buy(String productId) async {
    setState(() => _isPurchasing = true);
    final success = await _iapService.buy(productId);
    if (!success && mounted) setState(() => _isPurchasing = false);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 44),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.82,
        ),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
        decoration: _promoDialogDecoration(
          gradientColors: [
            const Color(0xFF1A1100),
            const Color(0xFF221800),
            const Color(0xFF0E0B00),
          ],
          glowColor: Colors.amber,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [
                        Colors.amber.withValues(alpha: 0.95),
                        Colors.orange.shade700.withValues(alpha: 0.85),
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.amber.withValues(alpha: 0.5),
                        blurRadius: 14,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.monetization_on_rounded,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Jeton Mağazası',
                        style: TextStyle(
                          color: Colors.amber,
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.3,
                        ),
                      ),
                      Text(
                        'Anında hesabınıza teslim edilir',
                        style: TextStyle(
                          color: Colors.amber.withValues(alpha: 0.65),
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
                _promoCloseButton(widget.onClose),
              ],
            ),

            const SizedBox(height: 6),
            Divider(color: Colors.amber.withValues(alpha: 0.2), height: 16),

            // Package list
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    for (final pkg in _coinPackages) ...[
                      _buildPackageCard(pkg),
                      const SizedBox(height: 8),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPackageCard(_CoinPackage pkg) {
    final product = _iapService.getProduct(pkg.productId);
    final displayPrice = product?.price ?? pkg.fallbackPrice;
    final canBuy = _iapReady && !_isPurchasing;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        gradient: pkg.isHotDeal
            ? const LinearGradient(
                colors: [Color(0xFF5C2900), Color(0xFF8B4513)],
              )
            : LinearGradient(
                colors: [
                  Colors.black.withValues(alpha: 0.45),
                  Colors.amber.withValues(alpha: 0.06),
                ],
              ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: pkg.isHotDeal
              ? Colors.orange.withValues(alpha: 0.7)
              : Colors.amber.withValues(alpha: 0.25),
          width: pkg.isHotDeal ? 1.5 : 0.8,
        ),
        boxShadow: pkg.isHotDeal
            ? [
                BoxShadow(
                  color: Colors.orange.withValues(alpha: 0.25),
                  blurRadius: 14,
                ),
              ]
            : null,
      ),
      child: Stack(
        children: [
          Row(
            children: [
              // Coin circle
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      Colors.amber.shade700,
                      Colors.amber.shade900.withValues(alpha: 0.3),
                    ],
                  ),
                  border: Border.all(
                    color: Colors.amber.withValues(alpha: 0.5),
                  ),
                ),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(pkg.emoji, style: const TextStyle(fontSize: 18)),
                      Text(
                        pkg.label,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // Name + badge
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${pkg.label} Jeton',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (pkg.isHotDeal)
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFFF6B35), Color(0xFFFFD700)],
                            ),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            '🔥 EN İYİ FİYAT',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              // Buy button
              ElevatedButton(
                onPressed: canBuy ? () => _buy(pkg.productId) : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: pkg.isHotDeal ? Colors.orange : Colors.amber,
                  disabledBackgroundColor: Colors.grey.shade800,
                  foregroundColor: Colors.black,
                  disabledForegroundColor: Colors.white38,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  elevation: pkg.isHotDeal ? 4 : 2,
                ),
                child: _isPurchasing
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.black,
                        ),
                      )
                    : Text(
                        displayPrice,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ────────────────────────────────────────────────────────────
// 3) CHEST SHOP PROMO DIALOG
// ────────────────────────────────────────────────────────────

class _ChestPromoDialog extends StatelessWidget {
  final SpaceCoinSystem coinSystem;
  final VoidCallback onCoinsChanged;
  final VoidCallback onClose;

  const _ChestPromoDialog({
    required this.coinSystem,
    required this.onCoinsChanged,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 44),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.82,
        ),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
        decoration: _promoDialogDecoration(
          gradientColors: [
            const Color(0xFF180828),
            const Color(0xFF0E1520),
            const Color(0xFF0A0E1A),
          ],
          glowColor: Colors.purpleAccent,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [
                        Colors.purple.withValues(alpha: 0.9),
                        Colors.deepPurpleAccent.withValues(alpha: 0.7),
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.purpleAccent.withValues(alpha: 0.45),
                        blurRadius: 14,
                      ),
                    ],
                  ),
                  child: const Text(
                    '🎁',
                    style: TextStyle(fontSize: 22),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Sandıklar',
                        style: TextStyle(
                          color: Colors.purpleAccent,
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.3,
                        ),
                      ),
                      Text(
                        'Ücretsiz sandığını almayı unutma!',
                        style: TextStyle(
                          color: Colors.purpleAccent.withValues(alpha: 0.65),
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
                _promoCloseButton(onClose),
              ],
            ),

            Divider(
              color: Colors.purpleAccent.withValues(alpha: 0.2),
              height: 18,
            ),

            // ChestShopSection embedded
            Flexible(
              child: SingleChildScrollView(
                child: ChestShopSection(
                  coinSystem: coinSystem,
                  onCoinsChanged: onCoinsChanged,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
