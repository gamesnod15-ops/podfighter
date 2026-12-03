import 'dart:math';
import 'package:flutter/material.dart';
import 'package:pod_fighter/l10n/app_localizations.dart';
import 'package:pod_fighter/models/game_models.dart';
import 'package:pod_fighter/services/monetization/iap_service.dart';
import 'package:pod_fighter/services/monetization/rewarded_ad_service.dart';
import 'package:pod_fighter/services/storage_service.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

class ChestShopSection extends StatefulWidget {
  final SpaceCoinSystem? coinSystem;
  final VoidCallback? onCoinsChanged;

  const ChestShopSection({super.key, this.coinSystem, this.onCoinsChanged});

  @override
  State<ChestShopSection> createState() => _ChestShopSectionState();
}

class _ChestShopSectionState extends State<ChestShopSection>
    with SingleTickerProviderStateMixin {
  bool _dailyFreeClaimed = false;
  bool _dailyAdClaimed = false;
  bool _isOpeningAd = false;
  bool _isPurchasingPremium = false;
  late AnimationController _shakeController;
  final IAPService _iapService = IAPService();
  bool _iapReady = false;

  static const String _premiumChestProductId = 'chest_premium';
  static const int _coinChestCost = 5000;
  static const int _coinChestMinReward = 8000;
  static const int _coinChestMaxReward = 20000;
  static const int _freeChestMinReward = 200;
  static const int _freeChestMaxReward = 800;
  static const int _adChestMinReward = 500;
  static const int _adChestMaxReward = 2000;
  static const int _premiumChestMinReward = 50000;
  static const int _premiumChestMaxReward = 200000;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _loadState();
    _initIAP();
  }

  @override
  void dispose() {
    _shakeController.dispose();
    _iapService.dispose();
    super.dispose();
  }

  Future<void> _loadState() async {
    final freeClaimed = await StorageService.isDailyFreeChestClaimed();
    final adClaimed = await StorageService.isDailyAdChestClaimed();
    if (mounted) {
      setState(() {
        _dailyFreeClaimed = freeClaimed;
        _dailyAdClaimed = adClaimed;
      });
    }
  }

  Future<void> _initIAP() async {
    _iapService.onPurchaseSuccess = _onPremiumPurchaseSuccess;
    _iapService.onPurchaseError = _onPremiumPurchaseError;
    _iapService.onPurchasePending = () {
      if (mounted) setState(() => _isPurchasingPremium = true);
    };
    await _iapService.initialize();
    if (mounted) setState(() => _iapReady = true);
  }

  int _randomReward(int min, int max) {
    return min + Random().nextInt(max - min + 1);
  }

  Future<void> _openFreeChest() async {
    if (_dailyFreeClaimed) return;
    final reward = _randomReward(_freeChestMinReward, _freeChestMaxReward);
    await StorageService.claimDailyFreeChest();
    await StorageService.addSpaceCoins(reward.toDouble());
    if (widget.coinSystem != null) {
      widget.coinSystem!.addCoins(reward.toDouble());
    }
    if (widget.onCoinsChanged != null) {
      widget.onCoinsChanged!();
    }
    if (mounted) {
      setState(() => _dailyFreeClaimed = true);
      _showChestRewardDialog(reward);
    }
  }

  Future<void> _openAdChest() async {
    if (_dailyAdClaimed || _isOpeningAd) return;
    setState(() => _isOpeningAd = true);

    final adService = RewardedAdService.instance;
    final earned = await adService.showRewardedAd();

    if (!mounted) return;
    setState(() => _isOpeningAd = false);

    if (!earned) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.ad_unavailable_message),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final reward = _randomReward(_adChestMinReward, _adChestMaxReward);
    await StorageService.claimDailyAdChest();
    await StorageService.addSpaceCoins(reward.toDouble());
    if (widget.coinSystem != null) {
      widget.coinSystem!.addCoins(reward.toDouble());
    }
    if (widget.onCoinsChanged != null) {
      widget.onCoinsChanged!();
    }
    if (mounted) {
      setState(() => _dailyAdClaimed = true);
      _showChestRewardDialog(reward);
    }
  }

  Future<void> _openCoinChest() async {
    final currentCoins = await StorageService.getSpaceCoins();
    if (currentCoins < _coinChestCost) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.insufficient_coins_message,
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }
    await StorageService.addSpaceCoins(-_coinChestCost.toDouble());
    if (widget.coinSystem != null) {
      widget.coinSystem!.addCoins(-_coinChestCost.toDouble());
    }
    final reward = _randomReward(_coinChestMinReward, _coinChestMaxReward);
    await StorageService.addSpaceCoins(reward.toDouble());
    if (widget.coinSystem != null) {
      widget.coinSystem!.addCoins(reward.toDouble());
    }
    if (widget.onCoinsChanged != null) {
      widget.onCoinsChanged!();
    }
    if (mounted) _showChestRewardDialog(reward);
  }

  Future<void> _openPremiumChest() async {
    if (_isPurchasingPremium) return;
    setState(() => _isPurchasingPremium = true);
    final success = await _iapService.buy(_premiumChestProductId);
    if (!success && mounted) {
      setState(() => _isPurchasingPremium = false);
      final notFound = _iapService.notFoundIds.contains(_premiumChestProductId);
      final queryErr = _iapService.lastQueryError;
      String msg;
      if (queryErr != null) {
        msg = 'Store error: $queryErr';
      } else if (notFound) {
        msg = 'Product not found on Play Store.';
      } else {
        msg = 'Product not available. Please try again later.';
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.red));
    }
  }

  void _onPremiumPurchaseSuccess(PurchaseDetails purchase) async {
    if (purchase.productID == _premiumChestProductId) {
      final reward = _randomReward(
        _premiumChestMinReward,
        _premiumChestMaxReward,
      );
      await StorageService.addSpaceCoins(reward.toDouble());
      if (widget.coinSystem != null) {
        widget.coinSystem!.addCoins(reward.toDouble());
      }
      if (widget.onCoinsChanged != null) {
        widget.onCoinsChanged!();
      }
      if (mounted) {
        setState(() => _isPurchasingPremium = false);
        _showChestRewardDialog(reward);
      }
    } else {
      if (mounted) setState(() => _isPurchasingPremium = false);
    }
  }

  void _onPremiumPurchaseError(String message) {
    if (mounted) {
      setState(() => _isPurchasingPremium = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Purchase failed: $message'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showChestRewardDialog(int coins) {
    final l = AppLocalizations.of(context)!;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.grey.shade900,
        title: Row(
          children: [
            const Text('🎁', style: TextStyle(fontSize: 28)),
            const SizedBox(width: 8),
            Text(
              l.chest_opened_title,
              style: const TextStyle(color: Colors.white),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset('assets/images/coin.png', width: 28, height: 28),
                const SizedBox(width: 8),
                Text(
                  '+$coins',
                  style: const TextStyle(
                    color: Colors.amber,
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              l.chest_opened_message(coins),
              style: const TextStyle(color: Colors.white70),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l.ok, style: const TextStyle(color: Colors.amber)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Daily Free Chest
        _buildChestCard(
          gradient: const LinearGradient(
            colors: [Color(0xFF1B5E20), Color(0xFF2E7D32)],
          ),
          borderColor: Colors.greenAccent,
          icon: '🟢',
          title: l.chest_free_title,
          subtitle: l.chest_free_subtitle,
          badge: null,
          buttonLabel: _dailyFreeClaimed
              ? l.chest_free_claimed
              : l.chest_free_open,
          buttonColor: _dailyFreeClaimed ? Colors.grey : Colors.greenAccent,
          buttonTextColor: _dailyFreeClaimed ? Colors.white54 : Colors.black,
          onTap: _dailyFreeClaimed ? null : _openFreeChest,
          rewardText: '$_freeChestMinReward - $_freeChestMaxReward',
        ),

        const SizedBox(height: 10),

        // Ad Chest
        _buildChestCard(
          gradient: const LinearGradient(
            colors: [Color(0xFF0D47A1), Color(0xFF1565C0)],
          ),
          borderColor: Colors.blueAccent,
          icon: '📺',
          title: l.chest_ad_title,
          subtitle: l.chest_ad_subtitle,
          badge: null,
          buttonLabel: _dailyAdClaimed
              ? l.chest_ad_claimed
              : (_isOpeningAd ? '...' : l.chest_ad_open),
          buttonColor: _dailyAdClaimed ? Colors.grey : Colors.blueAccent,
          buttonTextColor: _dailyAdClaimed ? Colors.white54 : Colors.white,
          onTap: (_dailyAdClaimed || _isOpeningAd) ? null : _openAdChest,
          rewardText: '$_adChestMinReward - $_adChestMaxReward',
        ),

        const SizedBox(height: 10),

        // Coin Chest
        _buildChestCard(
          gradient: const LinearGradient(
            colors: [Color(0xFF4A148C), Color(0xFF6A1B9A)],
          ),
          borderColor: Colors.purpleAccent,
          icon: '💜',
          title: l.chest_coin_title,
          subtitle: l.chest_coin_subtitle,
          badge: null,
          buttonLabel: l.chest_coin_open(_coinChestCost),
          buttonColor: Colors.purpleAccent,
          buttonTextColor: Colors.white,
          onTap: _openCoinChest,
          rewardText: '$_coinChestMinReward - $_coinChestMaxReward',
        ),

        const SizedBox(height: 10),

        // Premium Chest
        _buildChestCard(
          gradient: const LinearGradient(
            colors: [Color(0xFFB71C1C), Color(0xFFD32F2F)],
          ),
          borderColor: Colors.amberAccent,
          icon: '👑',
          title: l.chest_premium_title,
          subtitle: l.chest_premium_subtitle,
          badge: null,
          buttonLabel: _isPurchasingPremium
              ? '...'
              : l.purchase_simulation_title,
          buttonColor: Colors.amberAccent,
          buttonTextColor: Colors.black,
          onTap: (_isPurchasingPremium || !_iapReady)
              ? null
              : _openPremiumChest,
          rewardText: '$_premiumChestMinReward - $_premiumChestMaxReward',
        ),

        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildChestCard({
    required Gradient gradient,
    required Color borderColor,
    required String icon,
    required String title,
    required String subtitle,
    required String? badge,
    required String buttonLabel,
    required Color buttonColor,
    required Color buttonTextColor,
    required VoidCallback? onTap,
    required String rewardText,
  }) {
    return Container(
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: borderColor.withValues(alpha: 0.7),
          width: 1.5,
        ),
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Text(icon, style: const TextStyle(fontSize: 32)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Image.asset(
                            'assets/images/coin.png',
                            width: 12,
                            height: 12,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            rewardText,
                            style: const TextStyle(
                              color: Colors.amber,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                ElevatedButton(
                  onPressed: onTap,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: buttonColor,
                    disabledBackgroundColor: Colors.grey.shade700,
                    foregroundColor: buttonTextColor,
                    disabledForegroundColor: Colors.white54,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Text(
                    buttonLabel,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (badge != null)
            Positioned(
              top: 6,
              right: 6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.amber,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  badge,
                  style: const TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
