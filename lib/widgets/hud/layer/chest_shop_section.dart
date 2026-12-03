import 'dart:math';
import 'package:flutter/material.dart';
import 'package:pod_fighter/l10n/app_localizations.dart';
import 'package:pod_fighter/models/game_models.dart';
import 'package:pod_fighter/services/monetization/iap_service.dart';
import 'package:pod_fighter/services/monetization/rewarded_ad_service.dart';
import 'package:pod_fighter/services/storage_service.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:intl/intl.dart';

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
  double? _coins;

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
    final coins = await StorageService.getSpaceCoins();
    if (mounted) {
      setState(() {
        _coins = coins;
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
    if (mounted) {
      final coins = await StorageService.getSpaceCoins();
      if (!mounted) return;
      setState(() => _coins = coins);
      _showChestRewardDialog(reward);
    }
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

  String _range(BuildContext context, int min, int max) {
    final f = NumberFormat.decimalPattern(
      Localizations.localeOf(context).toString(),
    );
    return '${f.format(min)} – ${f.format(max)}';
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final costText = NumberFormat.decimalPattern(
      Localizations.localeOf(context).toString(),
    ).format(_coinChestCost);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Daily Free Chest
        _ChestRow(
          rowAsset: '$_dir/row_blank_daily.png',
          chestAsset: '$_dir/chest_daily.png',
          title: l.chest_free_title,
          subtitle: l.chest_free_subtitle,
          rewardText: _range(context, _freeChestMinReward, _freeChestMaxReward),
          button: _dailyFreeClaimed
              ? _ChestButton.claimed(
                  asset: '$_dir/button_blank_daily.png',
                  label: l.chest_free_claimed,
                )
              : _ChestButton(
                  asset: '$_dir/button_fill_daily.png',
                  icon: const Icon(
                    Icons.play_arrow_rounded,
                    color: Color(0xFF07361A),
                    size: 22,
                  ),
                  label: l.chest_free_open,
                  textColor: const Color(0xFF07361A),
                  onTap: _openFreeChest,
                ),
        ),
        const SizedBox(height: _rowGap),

        // Ad Chest
        _ChestRow(
          rowAsset: '$_dir/row_blank_ad.png',
          chestAsset: '$_dir/chest_ad.png',
          title: l.chest_ad_title,
          subtitle: l.chest_ad_subtitle,
          rewardText: _range(context, _adChestMinReward, _adChestMaxReward),
          button: _dailyAdClaimed
              ? _ChestButton.claimed(
                  asset: '$_dir/button_blank_ad.png',
                  label: l.chest_ad_claimed,
                )
              : _isOpeningAd
              ? _ChestButton.busy()
              : _ChestButton(
                  asset: '$_dir/button_fill_ad.png',
                  icon: Image.asset('$_dir/icon_video.png', height: 18),
                  label: l.chest_ad_open,
                  onTap: _openAdChest,
                ),
        ),
        const SizedBox(height: _rowGap),

        // Coin Chest
        _ChestRow(
          rowAsset: '$_dir/row_blank_coin.png',
          chestAsset: '$_dir/chest_coin.png',
          title: l.chest_coin_title,
          subtitle: l.chest_coin_subtitle,
          rewardText: _range(context, _coinChestMinReward, _coinChestMaxReward),
          // Not enough coins: neutral look, tap still explains why.
          button: _ChestButton(
            asset: (_coins != null && _coins! < _coinChestCost)
                ? '$_dir/button_neutral.png'
                : '$_dir/button_fill_coin.png',
            icon: Image.asset('$_dir/icon_gem.png', height: 17),
            label: l.chest_coin_open(costText),
            onTap: _openCoinChest,
          ),
        ),
        const SizedBox(height: _rowGap),

        // Premium Chest
        _ChestRow(
          rowAsset: '$_dir/row_blank_premium.png',
          chestAsset: '$_dir/chest_premium.png',
          title: l.chest_premium_title,
          subtitle: l.chest_premium_subtitle,
          rewardText: _range(
            context,
            _premiumChestMinReward,
            _premiumChestMaxReward,
          ),
          button: _isPurchasingPremium
              ? _ChestButton.busy()
              : !_iapReady
              ? _ChestButton.claimed(
                  asset: '$_dir/button_blank_premium.png',
                  label: l.purchase_simulation_title,
                )
              : _ChestButton(
                  asset: '$_dir/button_fill_premium.png',
                  icon: Image.asset('$_dir/icon_crown_dark.png', height: 16),
                  label: l.purchase_simulation_title,
                  textColor: const Color(0xFF2E1A00),
                  onTap: _openPremiumChest,
                ),
        ),
      ],
    );
  }

  static const String _dir = 'assets/images/chests';
  static const double _rowGap = 10;
}

/// One chest offer row, drawn on the row_blank_* artwork.
/// Proportions follow the 670x125 design rows.
class _ChestRow extends StatelessWidget {
  final String rowAsset;
  final String chestAsset;
  final String title;
  final String subtitle;
  final String rewardText;
  final _ChestButton button;

  const _ChestRow({
    required this.rowAsset,
    required this.chestAsset,
    required this.title,
    required this.subtitle,
    required this.rewardText,
    required this.button,
  });

  static const List<Shadow> _textShadow = [
    Shadow(color: Color(0x99000000), blurRadius: 3, offset: Offset(0, 1)),
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth;
        final h = (w * 0.215).clamp(70.0, 92.0);
        return SizedBox(
          height: h,
          child: Stack(
            children: [
              Positioned.fill(
                child: Image.asset(rowAsset, fit: BoxFit.fill),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(w * 0.018, 0, w * 0.024, 0),
                child: Row(
                  children: [
                    SizedBox(
                      width: h * 1.08,
                      height: h * 0.86,
                      child: Image.asset(chestAsset, fit: BoxFit.contain),
                    ),
                    SizedBox(width: w * 0.02),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              title,
                              maxLines: 1,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                shadows: _textShadow,
                              ),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontSize: 11,
                              shadows: _textShadow,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Image.asset(
                                'assets/images/chests/icon_gold.png',
                                width: 15,
                                height: 15,
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    rewardText,
                                    maxLines: 1,
                                    style: const TextStyle(
                                      color: Color(0xFFFFD54A),
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                      shadows: _textShadow,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    SizedBox(
                      width: w * 0.31,
                      height: (h * 0.5).clamp(36.0, 44.0),
                      child: button,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Image-backed chest action button with a small press animation.
class _ChestButton extends StatefulWidget {
  final String asset;
  final Widget? icon;
  final String label;
  final Color textColor;
  final VoidCallback? onTap;

  const _ChestButton({
    required this.asset,
    required this.label,
    this.icon,
    this.textColor = Colors.white,
    this.onTap,
  });

  /// Claimed / unavailable state: the dim variant of the row's color.
  const _ChestButton.claimed({required this.asset, required this.label})
    : icon = null,
      textColor = const Color(0x99FFFFFF),
      onTap = null;

  /// Waiting on an ad or a store action.
  const _ChestButton.busy()
    : asset = 'assets/images/chests/button_neutral_light.png',
      label = '...',
      icon = null,
      textColor = const Color(0xCCFFFFFF),
      onTap = null;

  @override
  State<_ChestButton> createState() => _ChestButtonState();
}

class _ChestButtonState extends State<_ChestButton> {
  bool _pressed = false;

  void _setPressed(bool v) {
    if (widget.onTap == null || _pressed == v) return;
    setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    final darkText = widget.textColor.computeLuminance() < 0.3;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onTapDown: (_) => _setPressed(true),
      onTapUp: (_) => _setPressed(false),
      onTapCancel: () => _setPressed(false),
      child: AnimatedScale(
        scale: _pressed ? 0.94 : 1.0,
        duration: const Duration(milliseconds: 90),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(widget.asset, fit: BoxFit.fill),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.icon != null) ...[
                      widget.icon!,
                      const SizedBox(width: 5),
                    ],
                    Text(
                      widget.label,
                      maxLines: 1,
                      style: TextStyle(
                        color: widget.textColor,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        shadows: darkText
                            ? null
                            : const [
                                Shadow(
                                  color: Color(0x80000000),
                                  blurRadius: 2,
                                  offset: Offset(0, 1),
                                ),
                              ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
