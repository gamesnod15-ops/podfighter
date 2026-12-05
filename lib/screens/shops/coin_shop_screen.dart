import 'dart:math' as math;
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

  // Galaxy Market layout: every element sits at its position on the
  // 928-wide design grid (referans/tam_ekran.png of the asset pack, where
  // all assets are placed 1:1), scaled by one factor to the screen width.
  static const String _gm = 'assets/images/galaxy-market';
  static const double _gridW = 928;

  /// The design's header starts 50 units down; inside the SafeArea we keep
  /// 16 of them, so every design y is shifted up by this much.
  static const double _yShift = 34;

  static const _packages = [
    (coins: 1000, price: '25 TRY', productId: 'coins_1000', y: 914.0),
    (coins: 5000, price: '100 TRY', productId: 'coins_5000', y: 1032.0),
    (coins: 10000, price: '130 TRY', productId: 'coins_10000', y: 1149.0),
    (coins: 100000, price: '1100 TRY', productId: 'coins_100000', y: 1264.0),
    (coins: 1000000, price: '4000 TRY', productId: 'coins_1000000', y: 1382.0),
  ];

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: const Color(0xFF020814),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: Image.asset(
              '$_gm/arkaplan_temiz_uzay.png',
              fit: BoxFit.cover,
              alignment: Alignment.bottomCenter,
            ),
          ),
          // The clean background is plain above the planet; add the
          // design's starfield, soft nebula and the planet rim top-right.
          const Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _MarketSkyPainter()),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, c) {
                final s = c.maxWidth / _gridW;
                Widget at(
                  double x,
                  double y,
                  double w,
                  double h,
                  Widget child,
                ) => Positioned(
                  left: x * s,
                  top: (y - _yShift) * s,
                  width: w * s,
                  height: h * s,
                  child: child,
                );
                Widget img(String name) =>
                    Image.asset('$_gm/$name', fit: BoxFit.fill);

                // Tall screens: spread the leftover height over the gaps
                // instead of packing everything at the top.
                const footerY = 1508.0;
                const neededH = footerY + 100 + 150 - _yShift;
                final extra = math.max(0.0, c.maxHeight / s - neededH);
                final gHead = extra * 0.08;
                final gChest = extra * 0.06;
                final gTitle = extra * 0.10;
                final gAfterTitle = extra * 0.05;
                final gPkg = extra * 0.07;
                final gFooter = extra * 0.07;
                final dTitle = gHead + 3 * gChest + gTitle;
                final dPkg = dTitle + gAfterTitle;
                final dFooter = dPkg + 4 * gPkg + gFooter;

                return SingleChildScrollView(
                  child: SizedBox(
                    width: c.maxWidth,
                    height: math.max(
                      c.maxHeight,
                      (footerY + 150 - _yShift + dFooter) * s,
                    ),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        // ── Header ──
                        at(175, 121, 566, 25, img('header_isik_cizgisi.png')),
                        at(240, 65, 450, 47, img('header_galaxy_market.png')),
                        at(750, 53, 149, 68, img('header_kartal.png')),
                        at(
                          36,
                          50,
                          120,
                          76,
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => Navigator.pop(context),
                            child: img('header_geri.png'),
                          ),
                        ),

                        // ── Chests ──
                        Positioned(
                          left: 54 * s,
                          top: (191 + gHead - _yShift) * s,
                          width: 823 * s,
                          child: ChestShopSection(
                            coinSystem: widget.coinSystem,
                            onCoinsChanged: widget.onPurchase,
                            galaxy: true,
                            galaxyExtraGap: gChest,
                          ),
                        ),

                        // ── Coin Shop title ──
                        at(
                          105,
                          857 + dTitle,
                          240,
                          25,
                          img('header_isik_cizgisi.png'),
                        ),
                        at(
                          585,
                          857 + dTitle,
                          240,
                          25,
                          img('header_isik_cizgisi.png'),
                        ),
                        at(
                          363,
                          847 + dTitle,
                          203,
                          44,
                          img('header_coin_shop.png'),
                        ),

                        // ── Coin packages ──
                        for (final (i, p) in _packages.indexed)
                          at(
                            54,
                            p.y + dPkg + i * gPkg,
                            823,
                            96,
                            _buildCoinPackage(
                              coins: p.coins,
                              price: p.price,
                              productId: p.productId,
                            ),
                          ),

                        // ── Footer: safety note + privacy policy ──
                        at(
                          54,
                          footerY + dFooter,
                          823,
                          40,
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              l.purchases_safe,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 26 * s,
                              ),
                            ),
                          ),
                        ),
                        at(
                          254,
                          footerY + dFooter + 52,
                          420,
                          48,
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => launchUrl(
                              Uri.parse(
                                'https://sites.google.com/view/policy-privacy-cs/ana-sayfa',
                              ),
                            ),
                            child: Center(
                              child: Text(
                                l.policy_privacy,
                                style: TextStyle(
                                  color: const Color(0xFF8FD3FF),
                                  fontSize: 26 * s,
                                  fontWeight: FontWeight.w600,
                                  decoration: TextDecoration.underline,
                                  decorationColor: const Color(0xFF8FD3FF),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// One coin package on the 823x96 grid of paketler_bos_paket.png.
  Widget _buildCoinPackage({
    required int coins,
    required String price,
    required String productId,
  }) {
    final product = _iapService.getProduct(productId);
    final displayPrice = product != null ? product.price : price;
    final isEnabled = !_isPurchasing;

    return LayoutBuilder(
      builder: (context, c) {
        final u = c.maxWidth / 823;
        return Stack(
          children: [
            Positioned.fill(
              child: Image.asset(
                '$_gm/paketler_bos_paket.png',
                fit: BoxFit.fill,
              ),
            ),
            Positioned(
              left: 26 * u,
              top: 20 * u,
              width: 58 * u,
              height: 56 * u,
              child: Image.asset('$_gm/ikonlar_altin_yigini.png'),
            ),
            Positioned(
              left: 103 * u,
              top: 21 * u,
              width: 480 * u,
              height: 50 * u,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  _formatNumber(coins),
                  maxLines: 1,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 40 * u,
                    fontWeight: FontWeight.w800,
                    height: 1.0,
                    shadows: [
                      Shadow(
                        color: const Color(0xA0000000),
                        blurRadius: 4 * u,
                        offset: Offset(0, 2 * u),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 629 * u,
              top: 14 * u,
              width: 171 * u,
              height: 66 * u,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: isEnabled
                    ? () => _startIAPPurchase(productId, coins)
                    : null,
                child: Opacity(
                  opacity: isEnabled ? 1.0 : 0.55,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(
                        '$_gm/butonlar_fiyat_bos.png',
                        fit: BoxFit.fill,
                      ),
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          16 * u,
                          6 * u,
                          16 * u,
                          10 * u,
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            displayPrice,
                            maxLines: 1,
                            style: TextStyle(
                              color: const Color(0xFF2A1800),
                              fontSize: 28 * u,
                              fontWeight: FontWeight.w900,
                              height: 1.0,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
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

/// Faint stars, two soft nebula glows and a planet rim peeking in at the
/// top-right, over the plain part of the market background.
class _MarketSkyPainter extends CustomPainter {
  const _MarketSkyPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    void glow(Offset c, double r, Color color) {
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [color, color.withValues(alpha: 0)],
          ).createShader(Rect.fromCircle(center: c, radius: r)),
      );
    }

    glow(Offset(w * 0.08, h * 0.30), w * 0.55, const Color(0x2A5A2FB0));
    glow(Offset(w * 0.95, h * 0.55), w * 0.60, const Color(0x22165FC8));
    glow(Offset(w * 0.20, h * 0.72), w * 0.45, const Color(0x1A3A1F8F));

    // Planet rim, top-right.
    final pc = Offset(w * 1.22, h * 0.035);
    final pr = w * 0.42;
    canvas.drawCircle(
      pc,
      pr,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.6, 0.1),
          colors: const [Color(0xFF0A2A55), Color(0xFF030B1C)],
        ).createShader(Rect.fromCircle(center: pc, radius: pr)),
    );
    canvas.drawCircle(
      pc,
      pr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.018
        ..color = const Color(0xAA3FA9FF)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.02),
    );
    canvas.drawCircle(
      pc,
      pr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.004
        ..color = const Color(0xCC9FDBFF),
    );

    // Stars (fixed seed so they don't jump between frames).
    final rnd = math.Random(2205);
    final star = Paint();
    for (var i = 0; i < 140; i++) {
      final p = Offset(rnd.nextDouble() * w, rnd.nextDouble() * h * 0.86);
      final big = rnd.nextDouble() < 0.12;
      star.color = Colors.white.withValues(
        alpha: big
            ? 0.55 + rnd.nextDouble() * 0.35
            : 0.15 + rnd.nextDouble() * 0.3,
      );
      canvas.drawCircle(p, big ? 1.3 : 0.7, star);
    }
  }

  @override
  bool shouldRepaint(covariant _MarketSkyPainter oldDelegate) => false;
}
