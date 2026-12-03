import 'dart:math';
import 'dart:ui' as ui;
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
// 2) COIN SHOP PROMO DIALOG
// ────────────────────────────────────────────────────────────
//
// Laid out on the 981x1175 grid of panels_ana_panel_bos.png (the design
// mock-up places the panel and every asset at 1:1 on that grid), then
// scaled by one factor to the dialog width.

const String _coinShopDir = 'assets/images/coin-shop';
const double _coinShopW = 981;
const double _coinShopH = 1175;

class _CoinPackage {
  final String productId;
  final int coins;
  final String fallbackPrice;
  final bool isHotDeal;

  /// Row title as written in the design (Turkish thousands separator).
  final String label;

  // Positions on the 981x1175 panel grid.
  final String icon;
  final Rect iconRect;
  final double labelX;
  final double labelCenterY;
  final String button;
  final Rect buttonRect;

  const _CoinPackage({
    required this.productId,
    required this.coins,
    required this.fallbackPrice,
    required this.label,
    required this.icon,
    required this.iconRect,
    required this.labelX,
    required this.labelCenterY,
    required this.button,
    required this.buttonRect,
    this.isHotDeal = false,
  });
}

const _coinPackages = [
  _CoinPackage(
    productId: 'coins_1000',
    coins: 1000,
    fallbackPrice: '25 TRY',
    label: '1.000 Jeton',
    icon: 'icons_1000.png',
    iconRect: Rect.fromLTWH(56, 280, 150, 133),
    labelX: 292,
    labelCenterY: 347,
    button: 'buttons_yazisiz_1.png',
    buttonRect: Rect.fromLTWH(702, 309, 228, 85),
  ),
  _CoinPackage(
    productId: 'coins_5000',
    coins: 5000,
    fallbackPrice: '100 TRY',
    label: '5.000 Jeton',
    icon: 'icons_5000.png',
    iconRect: Rect.fromLTWH(47, 435, 171, 141),
    labelX: 293,
    labelCenterY: 502,
    button: 'buttons_yazisiz_1.png',
    buttonRect: Rect.fromLTWH(706, 464, 228, 87),
  ),
  _CoinPackage(
    productId: 'coins_10000',
    coins: 10000,
    fallbackPrice: '130 TRY',
    label: '10.000 Jeton',
    icon: 'icons_10000_sandik.png',
    iconRect: Rect.fromLTWH(50, 606, 200, 183),
    labelX: 301,
    labelCenterY: 669,
    button: 'buttons_yazisiz_1.png',
    buttonRect: Rect.fromLTWH(707, 655, 228, 90),
    isHotDeal: true,
  ),
  _CoinPackage(
    productId: 'coins_100000',
    coins: 100000,
    fallbackPrice: '1.100 TRY',
    label: '100.000 Jeton',
    icon: 'icons_100000_kristal.png',
    iconRect: Rect.fromLTWH(47, 812, 185, 145),
    labelX: 299,
    labelCenterY: 878,
    button: 'buttons_yazisiz_1.png',
    buttonRect: Rect.fromLTWH(706, 841, 228, 88),
  ),
  _CoinPackage(
    productId: 'coins_1000000',
    coins: 1000000,
    fallbackPrice: '4.000 TRY',
    label: '1.000.000 Jeton',
    icon: 'icons_1000000_kasa.png',
    iconRect: Rect.fromLTWH(47, 965, 195, 165),
    labelX: 295,
    labelCenterY: 1041,
    button: 'buttons_yazisiz_1.png',
    buttonRect: Rect.fromLTWH(706, 1003, 228, 88),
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
    final screen = MediaQuery.of(context).size;
    const hInset = 12.0;
    // Fit the panel's fixed aspect inside the screen, leaving room for the
    // outer glow, so nothing ever spills past the frame.
    final maxW = screen.width - hInset * 2;
    final maxH = screen.height * 0.86;
    final w = min(min(maxW, maxH * _coinShopW / _coinShopH), 520.0);
    final s = w / _coinShopW;

    Widget at(Rect r, Widget child) => Positioned(
      left: r.left * s,
      top: r.top * s,
      width: r.width * s,
      height: r.height * s,
      child: child,
    );

    Widget img(String name, {BoxFit fit = BoxFit.fill}) =>
        Image.asset('$_coinShopDir/$name', fit: fit);

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: hInset),
      child: SizedBox(
        width: w,
        height: _coinShopH * s,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // Outer neon bloom that follows the chamfered frame.
            Positioned(
              left: -6 * s,
              top: -6 * s,
              right: -6 * s,
              bottom: -6 * s,
              child: IgnorePointer(
                child: Opacity(
                  opacity: 0.75,
                  child: ImageFiltered(
                    imageFilter: ui.ImageFilter.blur(
                      sigmaX: 22 * s,
                      sigmaY: 22 * s,
                    ),
                    child: Image.asset(
                      '$_coinShopDir/panels_ana_panel_bos.png',
                      fit: BoxFit.fill,
                      color: const Color(0xFF1E9BFF),
                      colorBlendMode: BlendMode.srcIn,
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fill(child: img('panels_ana_panel_bos.png')),

            // ── Header ──
            at(const Rect.fromLTWH(38, 70, 142, 140), img('icons_jeton.png')),
            Positioned(
              left: 198 * s,
              top: 78 * s,
              right: 150 * s,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  'Jeton Mağazası',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 52 * s,
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                    shadows: [
                      Shadow(
                        color: Colors.black.withValues(alpha: 0.5),
                        offset: Offset(0, 2 * s),
                        blurRadius: 4 * s,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 198 * s,
              top: 148 * s,
              right: 60 * s,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  'Anında hesabınıza teslim edilir!',
                  style: TextStyle(
                    color: const Color(0xFF5FF4F7),
                    fontSize: 31 * s,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                    shadows: [
                      Shadow(
                        color: const Color(0xFF00E5FF).withValues(alpha: 0.35),
                        blurRadius: 8 * s,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            at(
              const Rect.fromLTWH(849, 80, 92, 88),
              GestureDetector(
                onTap: widget.onClose,
                behavior: HitTestBehavior.opaque,
                child: img('buttons_kapat.png'),
              ),
            ),
            for (var i = 0; i < 2; i++)
              at(
                const Rect.fromLTWH(65.5, 200, 850, 50),
                IgnorePointer(child: img('effects_baslik_cizgisi.png')),
              ),

            // ── Best-price highlight (behind the 10.000 row) ──
            ..._buildPremiumGlow(s),

            // ── Package rows ──
            for (final pkg in _coinPackages) ..._buildPackageRow(pkg, s, img),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildPremiumGlow(double s) {
    // A light streak: an elliptical orange bloom with a thin hot core,
    // both brightest in the middle and fading towards the ends.
    Widget line(
      double left,
      double top,
      double width,
      double thickness, {
      double peak = 0.5,
    }) {
      const bloomH = 56.0;
      return Positioned(
        left: left * s,
        top: (top - bloomH / 2) * s,
        width: width * s,
        height: bloomH * s,
        child: IgnorePointer(
          child: Stack(
            children: [
              Positioned.fill(
                child: FractionallySizedBox(
                  alignment: Alignment(peak * 2 - 1, 0),
                  widthFactor: 0.8,
                  child: _ellipseGlow(const [
                    Color(0xCCFF8A10),
                    Color(0x55FF7A00),
                    Color(0x00FF7A00),
                  ], const [0, 0.45, 1]),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                top: (bloomH - thickness) / 2 * s,
                height: thickness * s,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: const [
                        Color(0x00FF8A00),
                        Color(0xC0FF9A20),
                        Color(0xFFFFC040),
                        Color(0xC0FF9A20),
                        Color(0x00FF8A00),
                      ],
                      stops: [0, peak * 0.4, peak, peak + (1 - peak) * 0.6, 1],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return [
      // Warm band between the two lines, strongest behind the chest and
      // feathered on every side so it melts into the panel.
      Positioned(
        left: 20 * s,
        top: 612 * s,
        width: 930 * s,
        height: 184 * s,
        child: IgnorePointer(
          child: ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (r) => const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0x00FFFFFF),
                Color(0xFFFFFFFF),
                Color(0xFFFFFFFF),
                Color(0x00FFFFFF),
              ],
              stops: [0, 0.12, 0.88, 1],
            ).createShader(r),
            child: const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0x00A04A00),
                    Color(0x80A04A00),
                    Color(0x58783800),
                    Color(0x30783800),
                    Color(0x00783800),
                  ],
                  stops: [0, 0.06, 0.35, 0.7, 0.95],
                ),
              ),
            ),
          ),
        ),
      ),
      Positioned(
        left: 25 * s,
        top: 603 * s,
        width: 930 * s,
        height: 190 * s,
        child: IgnorePointer(
          child: Opacity(
            opacity: 0.6,
            child: Image.asset(
              '$_coinShopDir/effects_premium_vurgu.png',
              fit: BoxFit.fill,
            ),
          ),
        ),
      ),
      // Hot glow behind the chest.
      Positioned(
        left: -110 * s,
        top: 538 * s,
        width: 520 * s,
        height: 320 * s,
        child: IgnorePointer(
          child: _ellipseGlow(const [
            Color(0xFFF08800),
            Color(0xE0D06800),
            Color(0x60A04C00),
            Color(0x00A04C00),
          ], const [0, 0.35, 0.7, 1]),
        ),
      ),
      line(180, 619, 600, 4),
      line(40, 787, 880, 3.5, peak: 0.25),
    ];
  }

  /// A radial glow stretched to fill its box, so it fades out exactly at
  /// the box edges (a plain RadialGradient gets clipped on wide boxes).
  Widget _ellipseGlow(List<Color> colors, List<double> stops) => FittedBox(
    fit: BoxFit.fill,
    child: SizedBox(
      width: 100,
      height: 100,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(colors: colors, stops: stops),
        ),
      ),
    ),
  );

  /// The chest art has its glow baked into an opaque box; fade its edges so
  /// no hard rectangle shows against the highlight.
  Widget _feather(Widget child) {
    Shader edge(Rect r, Alignment begin, Alignment end) => LinearGradient(
      begin: begin,
      end: end,
      colors: const [
        Color(0x00FFFFFF),
        Color(0xFFFFFFFF),
        Color(0xFFFFFFFF),
        Color(0x00FFFFFF),
      ],
      stops: const [0, 0.22, 0.8, 1],
    ).createShader(r);
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (r) =>
          edge(r, Alignment.centerLeft, Alignment.centerRight),
      child: ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (r) =>
            edge(r, Alignment.topCenter, Alignment.bottomCenter),
        child: child,
      ),
    );
  }

  List<Widget> _buildPackageRow(
    _CoinPackage pkg,
    double s,
    Widget Function(String, {BoxFit fit}) img,
  ) {
    final product = _iapService.getProduct(pkg.productId);
    final displayPrice = product?.price ?? pkg.fallbackPrice;
    final canBuy = _iapReady && !_isPurchasing;
    final r = pkg.buttonRect;

    return [
      Positioned(
        left: pkg.iconRect.left * s,
        top: pkg.iconRect.top * s,
        width: pkg.iconRect.width * s,
        height: pkg.iconRect.height * s,
        child: IgnorePointer(
          child: pkg.isHotDeal
              ? _feather(img(pkg.icon, fit: BoxFit.contain))
              : img(pkg.icon, fit: BoxFit.contain),
        ),
      ),
      Positioned(
        left: pkg.labelX * s,
        top: (pkg.labelCenterY - 35) * s,
        width: (690 - pkg.labelX) * s,
        height: 70 * s,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            pkg.label,
            style: TextStyle(
              color: const Color(0xFFF8F9F9),
              fontSize: 42 * s,
              fontWeight: FontWeight.w800,
              height: 1.0,
              shadows: [
                Shadow(
                  color: Colors.black.withValues(alpha: 0.55),
                  offset: Offset(0, 2 * s),
                  blurRadius: 4 * s,
                ),
              ],
            ),
          ),
        ),
      ),
      if (pkg.isHotDeal)
        Positioned(
          left: 299 * s,
          top: 707 * s,
          width: 246 * s,
          height: 52 * s,
          child: IgnorePointer(child: img('badges_en_iyi_fiyat.png')),
        ),
      Positioned(
        left: r.left * s,
        top: r.top * s,
        width: r.width * s,
        height: r.height * s,
        child: GestureDetector(
          onTap: canBuy ? () => _buy(pkg.productId) : null,
          behavior: HitTestBehavior.opaque,
          child: Stack(
            fit: StackFit.expand,
            children: [
              img(pkg.button),
              // Text sits on the button face, above the soft bottom glow.
              Padding(
                padding: EdgeInsets.fromLTRB(26 * s, 8 * s, 26 * s, 14 * s),
                child: Center(
                  child: _isPurchasing
                      ? SizedBox(
                          width: 30 * s,
                          height: 30 * s,
                          child: CircularProgressIndicator(
                            strokeWidth: 3.5 * s,
                            color: const Color(0xFF2C1F00),
                          ),
                        )
                      : FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            displayPrice,
                            maxLines: 1,
                            style: TextStyle(
                              color: const Color(0xFF2C1F00),
                              fontSize: 40 * s,
                              fontWeight: FontWeight.w900,
                              height: 1.0,
                            ),
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    ];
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
