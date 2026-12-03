import 'dart:math';
import 'package:flutter/material.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:pod_fighter/models/game_models.dart';
import 'package:pod_fighter/services/monetization/iap_service.dart';
import 'package:pod_fighter/services/storage_service.dart';
import 'package:pod_fighter/widgets/dialogs/daily_reward_chain_dialog.dart';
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
        builder: (ctx) => DailyRewardChainDialog(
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

  static const String _dir = 'assets/images/chests';

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 44),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.82,
        ),
        padding: const EdgeInsets.fromLTRB(20, 26, 20, 24),
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('$_dir/panel.png'),
            // Plain fill: a centerSlice frame was painted narrower than the
            // dialog, so the rows spilled past its right edge.
            fit: BoxFit.fill,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.only(left: 2),
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFF16345C), Color(0xFF0B1A33)],
                      ),
                      border: Border.all(
                        color: const Color(0xFF3FA9FF).withValues(alpha: 0.6),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF3FA9FF).withValues(alpha: 0.3),
                          blurRadius: 10,
                        ),
                      ],
                    ),
                    child: Image.asset(
                      '$_dir/chest_header_chest.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Sandıklar',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.2,
                            height: 1.1,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Farklı sandıklarla değerli ödüller kazan!',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Color(0xFF8FC8FF),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: onClose,
                    child: Image.asset(
                      '$_dir/button_close.png',
                      width: 38,
                      height: 35,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // ChestShopSection embedded in a recessed content well
            Flexible(
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF050D1E).withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: const Color(0xFF3FA9FF).withValues(alpha: 0.18),
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(10),
                    child: ChestShopSection(
                      coinSystem: coinSystem,
                      onCoinsChanged: onCoinsChanged,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
