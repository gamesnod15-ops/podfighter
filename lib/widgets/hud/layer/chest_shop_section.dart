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

  /// Galaxy Market look (market screen): the rows use the
  /// assets/images/galaxy-market artwork laid out on its 823x143 grid.
  /// The chest promo popup keeps the default look.
  final bool galaxy;

  /// Extra space between Galaxy rows, in row-grid units (823 wide), so the
  /// market screen can spread the rows over a tall screen.
  final double galaxyExtraGap;

  const ChestShopSection({
    super.key,
    this.coinSystem,
    this.onCoinsChanged,
    this.galaxy = false,
    this.galaxyExtraGap = 0,
  });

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
    if (widget.galaxy) return _buildGalaxy(l, costText);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Daily Free Chest
        _ChestRow(
          rowAsset: '$_dir/row_blank_daily.png',
          accent: const Color(0xFF46F08C),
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
          accent: const Color(0xFF3FA9FF),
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
          accent: const Color(0xFFC46BFF),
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
          accent: const Color(0xFFFFB63A),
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
  static const double _rowGap = 9;

  // ── Galaxy Market look ──

  static const String _gm = 'assets/images/galaxy-market';

  /// Gap between rows on the 823-wide row grid (design: 164 - 143).
  static const double galaxyRowGap = 20.5;

  Widget _buildGalaxy(AppLocalizations l, String costText) {
    const darkGreen = Color(0xFF062A16);
    const darkGold = Color(0xFF2E1A00);
    final notEnough = _coins != null && _coins! < _coinChestCost;
    final rows = <Widget>[
      _GalaxyChestRow(
        kind: 'free',
        title: l.chest_free_title,
        subtitle: l.chest_free_subtitle,
        rewardText: _range(context, _freeChestMinReward, _freeChestMaxReward),
        button: _dailyFreeClaimed
            ? _GalaxyButton.dim(kind: 'free', label: l.chest_free_claimed)
            : _GalaxyButton(
                kind: 'free',
                icon: (u) => Icon(
                  Icons.play_arrow_rounded,
                  color: darkGreen,
                  size: 50 * u,
                ),
                label: l.chest_free_open,
                textColor: darkGreen,
                onTap: _openFreeChest,
              ),
      ),
      _GalaxyChestRow(
        kind: 'ad',
        title: l.chest_ad_title,
        subtitle: l.chest_ad_subtitle,
        rewardText: _range(context, _adChestMinReward, _adChestMaxReward),
        button: _dailyAdClaimed
            ? _GalaxyButton.dim(kind: 'ad', label: l.chest_ad_claimed)
            : _isOpeningAd
            ? const _GalaxyButton.dim(kind: 'ad', label: '...')
            : _GalaxyButton(
                kind: 'ad',
                icon: (u) =>
                    Image.asset('$_dir/icon_video.png', height: 40 * u),
                label: l.chest_ad_open,
                onTap: _openAdChest,
              ),
      ),
      _GalaxyChestRow(
        kind: 'coin',
        title: l.chest_coin_title,
        subtitle: l.chest_coin_subtitle,
        rewardText: _range(context, _coinChestMinReward, _coinChestMaxReward),
        // Not enough coins: dimmed, tap still explains why.
        button: _GalaxyButton(
          kind: 'coin',
          icon: (u) => Image.asset('$_dir/icon_gem.png', height: 38 * u),
          label: l.chest_coin_open(costText),
          dimmed: notEnough,
          onTap: _openCoinChest,
        ),
      ),
      _GalaxyChestRow(
        kind: 'premium',
        title: l.chest_premium_title,
        subtitle: l.chest_premium_subtitle,
        rewardText: _range(
          context,
          _premiumChestMinReward,
          _premiumChestMaxReward,
        ),
        button: _isPurchasingPremium
            ? const _GalaxyButton.dim(kind: 'premium', label: '...')
            : !_iapReady
            ? _GalaxyButton.dim(
                kind: 'premium',
                label: l.purchase_simulation_title,
              )
            : _GalaxyButton(
                kind: 'premium',
                icon: (u) =>
                    Image.asset('$_dir/icon_crown_dark.png', height: 36 * u),
                label: l.purchase_simulation_title,
                textColor: darkGold,
                onTap: _openPremiumChest,
              ),
      ),
    ];
    return LayoutBuilder(
      builder: (context, c) {
        final u = c.maxWidth / 823;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0)
                SizedBox(height: (galaxyRowGap + widget.galaxyExtraGap) * u),
              rows[i],
            ],
          ],
        );
      },
    );
  }
}

/// One Galaxy Market chest row on the 823x143 grid of sandiklar_*_bos.png:
/// the card art (border, glow and stripes baked in), the chest, live texts
/// and the action button, each at its design position.
class _GalaxyChestRow extends StatelessWidget {
  final String kind;
  final String title;
  final String subtitle;
  final String rewardText;
  final _GalaxyButton button;

  const _GalaxyChestRow({
    required this.kind,
    required this.title,
    required this.subtitle,
    required this.rewardText,
    required this.button,
  });

  static const String _gm = 'assets/images/galaxy-market';

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final u = c.maxWidth / 823;
        List<Shadow> shadow() => [
          Shadow(
            color: const Color(0xA0000000),
            blurRadius: 4 * u,
            offset: Offset(0, 2 * u),
          ),
        ];
        Widget text(
          String t, {
          required double left,
          required double centerY,
          required double right,
          required TextStyle style,
        }) => Positioned(
          left: left * u,
          top: (centerY - 25) * u,
          width: (right - left) * u,
          height: 50 * u,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(t, maxLines: 1, style: style),
          ),
        );
        return SizedBox(
          height: 143 * u,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: Image.asset(
                  '$_gm/sandiklar_${kind}_bos.png',
                  fit: BoxFit.fill,
                ),
              ),
              Positioned(
                left: 26 * u,
                top: 17 * u,
                width: 161 * u,
                height: 109 * u,
                child: Image.asset('$_gm/ikonlar_${kind}_sandik.png'),
              ),
              text(
                title,
                left: 220,
                centerY: 29,
                right: 530,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 32 * u,
                  fontWeight: FontWeight.w800,
                  height: 1.0,
                  shadows: shadow(),
                ),
              ),
              text(
                subtitle,
                left: 221,
                centerY: 69,
                right: 530,
                style: TextStyle(
                  color: const Color(0xFFDBE6E0),
                  fontSize: 24 * u,
                  fontWeight: FontWeight.w500,
                  height: 1.0,
                  shadows: shadow(),
                ),
              ),
              Positioned(
                left: 216 * u,
                top: 93 * u,
                width: 36 * u,
                height: 35 * u,
                child: Image.asset('$_gm/ikonlar_tek_altin.png'),
              ),
              text(
                rewardText,
                left: 260,
                centerY: 110,
                right: 535,
                style: TextStyle(
                  color: const Color(0xFFF6EA18),
                  fontSize: 27 * u,
                  fontWeight: FontWeight.w800,
                  height: 1.0,
                  shadows: shadow(),
                ),
              ),
              Positioned(
                left: 542 * u,
                top: 35 * u,
                width: 258 * u,
                height: 69 * u,
                child: button,
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Blank butonlar_*_bos.png with a live icon + label and a press animation.
class _GalaxyButton extends StatefulWidget {
  final String kind;
  final Widget Function(double u)? icon;
  final String label;
  final Color textColor;
  final bool dimmed;
  final VoidCallback? onTap;

  const _GalaxyButton({
    required this.kind,
    required this.label,
    this.icon,
    this.textColor = Colors.white,
    this.dimmed = false,
    this.onTap,
  });

  /// Claimed / waiting / unavailable: the same color, dimmed, no tap.
  const _GalaxyButton.dim({required this.kind, required this.label})
    : icon = null,
      textColor = Colors.white,
      dimmed = true,
      onTap = null;

  @override
  State<_GalaxyButton> createState() => _GalaxyButtonState();
}

class _GalaxyButtonState extends State<_GalaxyButton> {
  bool _pressed = false;

  void _setPressed(bool v) {
    if (widget.onTap == null || _pressed == v) return;
    setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    final darkText = widget.textColor.computeLuminance() < 0.3;
    return LayoutBuilder(
      builder: (context, c) {
        final u = c.maxWidth / 258;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          onTapDown: (_) => _setPressed(true),
          onTapUp: (_) => _setPressed(false),
          onTapCancel: () => _setPressed(false),
          child: AnimatedScale(
            scale: _pressed ? 0.94 : 1.0,
            duration: const Duration(milliseconds: 90),
            child: Opacity(
              opacity: widget.dimmed ? 0.55 : 1.0,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    '${_ChestShopSectionState._gm}/butonlar_${widget.kind}_bos.png',
                    fit: BoxFit.fill,
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(22 * u, 8 * u, 22 * u, 12 * u),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (widget.icon != null) ...[
                            widget.icon!(u),
                            SizedBox(width: 12 * u),
                          ],
                          Text(
                            widget.label,
                            maxLines: 1,
                            style: TextStyle(
                              color: widget.textColor,
                              fontSize: 30 * u,
                              fontWeight: FontWeight.w800,
                              height: 1.0,
                              shadows: darkText
                                  ? null
                                  : [
                                      Shadow(
                                        color: const Color(0x90000000),
                                        blurRadius: 3 * u,
                                        offset: Offset(0, 1.5 * u),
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
          ),
        );
      },
    );
  }
}

/// One chest offer row: row_blank_* artwork plus a glowing stroke,
/// a soft color sweep, corner stripes and a lit chest, like the design.
class _ChestRow extends StatelessWidget {
  final String rowAsset;
  final Color accent;
  final String chestAsset;
  final String title;
  final String subtitle;
  final String rewardText;
  final _ChestButton button;

  const _ChestRow({
    required this.rowAsset,
    required this.accent,
    required this.chestAsset,
    required this.title,
    required this.subtitle,
    required this.rewardText,
    required this.button,
  });

  static const List<Shadow> _textShadow = [
    Shadow(color: Color(0x99000000), blurRadius: 3, offset: Offset(0, 1)),
  ];

  // Slightly brighter, more saturated chest art.
  static const ColorFilter _chestBoost = ColorFilter.matrix(<double>[
    1.18, 0, 0, 0, 8, //
    0, 1.18, 0, 0, 8, //
    0, 0, 1.18, 0, 8, //
    0, 0, 0, 1, 0,
  ]);

  @override
  Widget build(BuildContext context) {
    const radius = 14.0;
    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth;
        final h = (w * 0.205).clamp(64.0, 82.0);
        return Container(
          height: h,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(
              color: accent.withValues(alpha: 0.95),
              width: 1.4,
            ),
            boxShadow: [
              BoxShadow(color: accent.withValues(alpha: 0.45), blurRadius: 9),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(radius - 1),
            child: Stack(
              children: [
                Positioned.fill(child: Image.asset(rowAsset, fit: BoxFit.fill)),
                // Color sweep: lit from the left, darker toward the button.
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [
                          accent.withValues(alpha: 0.30),
                          accent.withValues(alpha: 0.08),
                          Colors.black.withValues(alpha: 0.10),
                        ],
                        stops: const [0.0, 0.55, 1.0],
                      ),
                    ),
                  ),
                ),
                // Inner top highlight.
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: h * 0.45,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.white.withValues(alpha: 0.10),
                          Colors.white.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: 6,
                  bottom: 3,
                  width: w * 0.16,
                  height: 9,
                  child: CustomPaint(painter: _StripePainter(accent)),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(w * 0.025, 0, w * 0.03, 0),
                  child: Row(
                    children: [
                      SizedBox(
                        width: h * 1.0,
                        height: h,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Container(
                              width: h * 0.95,
                              height: h * 0.8,
                              decoration: BoxDecoration(
                                gradient: RadialGradient(
                                  colors: [
                                    accent.withValues(alpha: 0.55),
                                    accent.withValues(alpha: 0.0),
                                  ],
                                ),
                              ),
                            ),
                            ColorFiltered(
                              colorFilter: _chestBoost,
                              child: Image.asset(
                                chestAsset,
                                width: h * 0.92,
                                height: h * 0.74,
                                fit: BoxFit.contain,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: w * 0.025),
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
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  shadows: _textShadow,
                                ),
                              ),
                            ),
                            const SizedBox(height: 2),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                subtitle,
                                maxLines: 1,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.85),
                                  fontSize: 10,
                                  shadows: _textShadow,
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Image.asset(
                                  'assets/images/chests/icon_gold.png',
                                  width: 14,
                                  height: 14,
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
                                        fontSize: 12.5,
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
                        width: w * 0.32,
                        height: (h * 0.48).clamp(32.0, 38.0),
                        child: button,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Diagonal accent stripes in the row's bottom-right corner.
class _StripePainter extends CustomPainter {
  final Color color;
  _StripePainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color.withValues(alpha: 0.35);
    const gap = 7.0;
    const band = 4.0;
    for (double x = 0; x < size.width; x += gap) {
      final path = Path()
        ..moveTo(x + size.height, 0)
        ..lineTo(x + size.height + band, 0)
        ..lineTo(x + band, size.height)
        ..lineTo(x, size.height)
        ..close();
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _StripePainter old) => old.color != color;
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
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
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
