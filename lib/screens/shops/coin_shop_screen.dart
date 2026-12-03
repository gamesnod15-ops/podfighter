import 'package:pod_fighter/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:pod_fighter/services/monetization/iap_service.dart';
import '../../models/game_models.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:pod_fighter/services/storage_service.dart';
import 'package:pod_fighter/widgets/hud/layer/chest_shop_section.dart';

class CoinShopScreen extends StatefulWidget {
  final SpaceCoinSystem? coinSystem;
  final VoidCallback? onPurchase;

  const CoinShopScreen({super.key, this.coinSystem, this.onPurchase});

  @override
  State<CoinShopScreen> createState() => _CoinShopScreenState();
}

class _CoinShopScreenState extends State<CoinShopScreen> {
  final IAPService _iapService = IAPService();
  bool _isPurchasing = false;

  @override
  void initState() {
    super.initState();
    _initIAP();
  }

  @override
  void dispose() {
    _iapService.dispose();
    super.dispose();
  }

  Future<void> _initIAP() async {
    _iapService.onPurchaseSuccess = _onPurchaseSuccess;
    _iapService.onPurchaseError = _onPurchaseError;
    _iapService.onPurchasePending = _onPurchasePending;
    await _iapService.initialize();
    if (mounted) setState(() {});
  }

  Future<void> _startIAPPurchase(String productId, int coins) async {
    setState(() => _isPurchasing = true);
    final success = await _iapService.buy(productId);
    if (!success && mounted) {
      setState(() => _isPurchasing = false);
      final notFound = _iapService.notFoundIds.contains(productId);
      final queryErr = _iapService.lastQueryError;
      String msg;
      if (queryErr != null) {
        msg = 'Store error: $queryErr';
      } else if (notFound) {
        msg =
            'Product "$productId" not found on Play Store. Make sure the app is installed via the Play Store testing track.';
      } else {
        msg = 'Product not available. Please try again later.';
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.red));
    }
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
      if (widget.coinSystem != null) {
        widget.coinSystem!.addCoins(coins.toDouble());
      }
      await StorageService.addSpaceCoins(coins.toDouble());
      if (widget.onPurchase != null) {
        widget.onPurchase!();
      }
    }
    if (mounted) {
      setState(() => _isPurchasing = false);
      if (coins > 0) {
        showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: Colors.grey.shade900,
            title: Text(
              AppLocalizations.of(context)!.purchase_successful,
              style: const TextStyle(color: Colors.white),
            ),
            content: Text(
              AppLocalizations.of(context)!.received_coins(coins),
              style: const TextStyle(color: Colors.white70),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(AppLocalizations.of(context)!.ok),
              ),
            ],
          ),
        );
      }
    }
  }

  void _onPurchaseError(String message) {
    if (mounted) {
      setState(() => _isPurchasing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Purchase failed: $message'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _onPurchasePending() {
    if (mounted) setState(() => _isPurchasing = true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        padding: EdgeInsets.all(30),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.fromARGB(255, 17, 41, 113), // daha koyu
              Color.fromARGB(255, 23, 31, 66),
              Color.fromARGB(255, 13, 22, 48),
            ],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Row(
                  children: [
                    // Geri butonu
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(15),
                        onTap: () {
                          Navigator.pop(context);
                        },
                        child: Image.asset(
                          'assets/images/icons/back-row-ic.png',
                          width: 36,
                          height: 36,
                        ),
                      ),
                    ),

                    Spacer(),
                    // Başlık
                    Text(
                      AppLocalizations.of(context)!.coin_shop_title,
                      style: TextStyle(
                        fontSize: 24,
                        color: Colors.white,
                        letterSpacing: 4,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 25),

                // ── Sandıklar (ilk sırada) ──
                ChestShopSection(
                  coinSystem: widget.coinSystem,
                  onCoinsChanged: widget.onPurchase,
                ),

                // Ayırıcı
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Divider(color: Colors.white24, thickness: 1),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Text(
                          AppLocalizations.of(context)!.coin_shop_title,
                          style: TextStyle(
                            color: Colors.amber,
                            fontSize: 13,
                            letterSpacing: 2,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Divider(color: Colors.white24, thickness: 1),
                      ),
                    ],
                  ),
                ),

                // Coin Packages
                ListView(
                  shrinkWrap: true,
                  physics: NeverScrollableScrollPhysics(),
                  children: [
                    _buildCoinPackage(
                      coins: 1000,
                      price: '25 TRY',
                      productId: 'coins_1000',
                    ),
                    SizedBox(height: 10),
                    _buildCoinPackage(
                      coins: 5000,
                      price: '100 TRY',
                      productId: 'coins_5000',
                    ),
                    SizedBox(height: 10),
                    _buildCoinPackage(
                      coins: 10000,
                      price: '130 TRY',
                      productId: 'coins_10000',
                    ),
                    SizedBox(height: 10),
                    _buildCoinPackage(
                      coins: 100000,
                      price: '1100 TRY',
                      productId: 'coins_100000',
                    ),
                    SizedBox(height: 10),
                    _buildCoinPackage(
                      coins: 1000000,
                      price: '4000 TRY',
                      productId: 'coins_1000000',
                    ),
                  ],
                ),

                SizedBox(height: 15),

                // Text below the coin list
                Text(
                  AppLocalizations.of(context)!.purchases_safe,
                  style: TextStyle(color: Colors.white70, fontSize: 16),
                  textAlign: TextAlign.center,
                ),

                SizedBox(height: 15),

                // External Coin Shop Link
                ElevatedButton(
                  onPressed: () {
                    // Open external coin shop link
                    launchUrl(
                      Uri.parse(
                        'https://sites.google.com/view/policy-privacy-cs/ana-sayfa',
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.amber,
                    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(
                    AppLocalizations.of(context)!.policy_privacy,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                ),
                SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCoinPackage({
    required int coins,
    required String price,
    required String productId,
  }) {
    final product = _iapService.getProduct(productId);
    final displayPrice = product != null ? product.price : price;
    final isEnabled = !_isPurchasing;

    return Container(
      padding: EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color.fromARGB(255, 0, 0, 0).withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Image.asset('assets/images/coin.png', width: 15, height: 15),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              _formatNumber(coins),
              style: TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: isEnabled
                ? () => _startIAPPurchase(productId, coins)
                : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.amber,
              disabledBackgroundColor: Colors.grey.shade700,
              foregroundColor: Colors.black,
              disabledForegroundColor: Colors.white60,
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text(
              displayPrice,
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  String _formatNumber(int number) {
    if (number >= 1000000) {
      return '${(number / 1000000).toStringAsFixed(1)}M';
    } else if (number >= 1000) {
      return '${(number / 1000).toStringAsFixed(0)},000';
    }
    return number.toString();
  }
}
