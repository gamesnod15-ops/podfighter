import 'dart:async';

import 'package:flutter/material.dart';
import 'package:pod_fighter/widgets/skin_widget/skin_card_open_animation_widget.dart';

import '../../models/skin_models.dart';
import '../../services/storage_service.dart';
import '../../widgets/skin_widget/skin_card_widget.dart';

class SkinCollectionScreen extends StatefulWidget {
  const SkinCollectionScreen({super.key});

  @override
  State<SkinCollectionScreen> createState() => _SkinCollectionScreenState();
}

class _SkinCollectionScreenState extends State<SkinCollectionScreen> {
  List<SkinCard> skinCards = [];
  List<PodSkin> podSkins = [];
  List<String> ownedSkinIds = [];
  String? activeSkinId;
  SkinCard? _animatingCard;
  bool _batchMode = false;
  Completer<void>? _animationCompleter;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final skinCardsRaw = await StorageService.getSkinCardsRaw();
    skinCards = skinCardsRaw
        .map(
          (e) => SkinCard(
            id: e['id'],
            podSkinId: e['podSkinId'],
            cardType: e['cardType'] ?? 'normal',
            rewardType: e['rewardType'],
            rewardAmount: e['rewardAmount'] ?? 0,
            isOpened: e['isOpened'] ?? false,
          ),
        )
        .toList();

    podSkins = [
      ...podSkinsForCardType('normal'),
      ...podSkinsForCardType('elementary'),
      ...podSkinsForCardType('supernova'),
      ...podSkinsForCardType('legendary'),
    ];

    activeSkinId = await StorageService.getActiveSkin();
    ownedSkinIds = await StorageService.getOwnedPodSkins();
    if (!mounted) return;
    setState(() {});
  }

  PodSkin _podSkinForCard(SkinCard card) {
    return previewPodSkinForCard(card);
  }

  Future<void> _openCard(SkinCard card, {bool skipAnimation = false}) async {
    card.isOpened = true;
    await StorageService.updateSkinCard({
      'id': card.id,
      'podSkinId': card.podSkinId,
      'cardType': card.cardType,
      'rewardType': card.rewardType,
      'rewardAmount': card.rewardAmount,
      'isOpened': true,
    });
    if (card.isRewardCard) {
      await _grantRewardFromCard(card);
    } else {
      await StorageService.addPodSkin(card.podSkinId);
    }

    if (skipAnimation) {
      await _removeOpenedCard(card);
      return;
    }

    final completer = Completer<void>();
    if (!mounted) return;
    setState(() {
      _animatingCard = card;
      _animationCompleter = completer;
    });
    await completer.future;
  }

  Future<void> _removeOpenedCard(SkinCard card) async {
    await StorageService.removeSkinCard(card.id);

    if (!mounted) return;
    setState(() {
      skinCards.removeWhere((c) => c.id == card.id);
    });

    ownedSkinIds = await StorageService.getOwnedPodSkins();
    if (!mounted) return;
    setState(() {});
  }

  void _onAnimationEnd() async {
    if (_animatingCard == null) return;
    final card = _animatingCard!;
    final completer = _animationCompleter;

    await _removeOpenedCard(card);

    if (mounted) {
      setState(() {
        _animatingCard = null;
        _animationCompleter = null;
      });
    }

    if (completer != null && !completer.isCompleted) {
      completer.complete();
    }
  }

  Future<void> _grantRewardFromCard(SkinCard card) async {
    switch (card.rewardType) {
      case 'gold':
        await StorageService.addSpaceCoins(card.rewardAmount.toDouble());
        break;
      case 'stone':
        await StorageService.addAllQuestProgress(stone: card.rewardAmount);
        break;
      case 'food':
        await StorageService.addAllQuestProgress(food: card.rewardAmount);
        break;
    }
  }

  String _cardAssetForType(String cardType) {
    switch (cardType) {
      case 'elementary':
        return 'assets/images/skin/cards/card-yellow.png';
      case 'legendary':
        return 'assets/images/skin/cards/card-blue.png';
      case 'supernova':
        return 'assets/images/skin/cards/card-green.png';
      case 'normal':
        return 'assets/images/skin/cards/card-gray.png';
      default:
        return 'assets/images/skin/cards/card-gray.png';
    }
  }

  Future<void> _openAllCards() async {
    if (skinCards.isEmpty || _animatingCard != null || _batchMode) return;

    final cardsCopy = List<SkinCard>.from(skinCards);
    final total = cardsCopy.length;

    setState(() {
      _batchMode = true;
    });

    try {
      for (final card in cardsCopy) {
        if (!mounted) return;
        await _openCard(card);
        if (!mounted) return;
        await Future<void>.delayed(const Duration(milliseconds: 250));
      }

      ownedSkinIds = await StorageService.getOwnedPodSkins();
      if (!mounted) return;
      setState(() {});

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$total kart açıldı! Skinler koleksiyona eklendi.'),
          backgroundColor: const Color(0xFF1DB954),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _batchMode = false;
        });
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Görünüm: referans tasarım 928x1648 piksel üzerinden ölçeklenir.
  // ---------------------------------------------------------------------------

  static const String _assetDir = 'assets/images/skin-collection';
  static const double _designWidth = 928;
  static const int _columns = 5;
  static const Color _bgTopColor = Color(0xFF000D1D);
  static const Color _bgBottomColor = Color(0xFF001528);

  bool get _busy => _batchMode || _animatingCard != null;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final s = media.size.width / _designWidth;

    return Scaffold(
      backgroundColor: _bgTopColor,
      body: Stack(
        children: [
          // Arka plan genişliğe oturur ve güvenli alanın altına hizalanır;
          // böylece "Tümünü Aç" butonu görseldeki yerine tam denk gelir.
          // Üstte kalan boşluk görselin üst rengiyle dolar.
          const Positioned.fill(child: ColoredBox(color: _bgTopColor)),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: media.padding.bottom,
            child: const ColoredBox(color: _bgBottomColor),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: media.padding.bottom,
            child: Image.asset(
              '$_assetDir/bg.png',
              fit: BoxFit.fitWidth,
              filterQuality: FilterQuality.medium,
            ),
          ),
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                _buildHeader(s),
                Expanded(child: _buildGrid(s, media.padding.bottom)),
              ],
            ),
          ),
          if (skinCards.isNotEmpty)
            Positioned(
              right: 40 * s,
              bottom: 66 * s + media.padding.bottom,
              child: _buildOpenAllButton(s),
            ),
          if (_animatingCard != null)
            Positioned.fill(
              child: Container(
                color: Colors.black54,
                alignment: Alignment.center,
                child: SkinCardOpenAnimationWidget(
                  cardAsset: _cardAssetForType(_animatingCard!.cardType),
                  skinName: _podSkinForCard(_animatingCard!).name,
                  skinAsset: _podSkinForCard(_animatingCard!).assetPath,
                  autoPlay: _batchMode,
                  onAnimationEnd: _onAnimationEnd,
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Başlık: solda geri butonu, ortada "Skin Koleksiyonu", sağda amblem;
  /// altında parlayan çizgi.
  Widget _buildHeader(double s) {
    return SizedBox(
      height: 160 * s,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            top: 62 * s,
            left: 0,
            right: 0,
            child: Center(
              child: Image.asset(
                '$_assetDir/title.png',
                width: 380 * s,
                height: 45 * s,
                filterQuality: FilterQuality.medium,
              ),
            ),
          ),
          Positioned(
            top: 56 * s,
            right: 40 * s,
            child: Image.asset(
              '$_assetDir/header_emblem.png',
              width: 70 * s,
              height: 56 * s,
              filterQuality: FilterQuality.medium,
            ),
          ),
          Positioned(
            top: 122 * s,
            left: 0,
            right: 0,
            child: Center(
              child: Image.asset(
                '$_assetDir/header_line.png',
                width: 635 * s,
                height: 29 * s,
              ),
            ),
          ),
          Positioned(
            top: 34 * s,
            left: 24 * s,
            child: _PressableImage(
              asset: '$_assetDir/btn_back.png',
              width: 114 * s,
              height: 77 * s,
              // Küçük ekranlarda parmakla basılabilsin diye dokunma alanı geniş.
              hitPadding: 12 * s,
              onTap: () => Navigator.pop(context),
            ),
          ),
        ],
      ),
    );
  }

  /// 5 sütunlu kart ızgarası. Boş hücreler ekranın sonuna kadar
  /// ince neon çizgilerle gösterilir.
  Widget _buildGrid(double s, double bottomInset) {
    final sidePad = 45 * s;
    return LayoutBuilder(
      builder: (context, constraints) {
        final gridWidth = constraints.maxWidth - sidePad * 2;
        final cellW = gridWidth / _columns;
        final cellH = cellW * 1.235;
        final cardW = cellW * 0.78;
        final cardH = cardW / SkinCardWidget.aspectRatio;

        // Kartlar "Tümünü Aç" butonunun altında kalmasın diye boşluk.
        final bottomSpace = skinCards.isEmpty
            ? 0.0
            : (103 + 66 + 24) * s + bottomInset;
        final filledRows = (skinCards.length / _columns).ceil();
        final viewportRows = ((constraints.maxHeight - 10 * s) / cellH).ceil();
        final rows = filledRows > viewportRows ? filledRows : viewportRows;

        return Stack(
          children: [
            SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                sidePad,
                10 * s,
                sidePad,
                bottomSpace,
              ),
              child: SizedBox(
                width: gridWidth,
                height: rows * cellH,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: IgnorePointer(
                        child: CustomPaint(
                          painter: _CollectionGridPainter(
                            columns: _columns,
                            rows: rows,
                            filledCount: skinCards.length,
                            cellWidth: cellW,
                            cellHeight: cellH,
                            strokeWidth: (2.2 * s).clamp(1.0, 2.0),
                          ),
                        ),
                      ),
                    ),
                    for (var i = 0; i < skinCards.length; i++)
                      Positioned(
                        left: (i % _columns) * cellW + (cellW - cardW) / 2,
                        top: (i ~/ _columns) * cellH + (cellH - cardH) / 2,
                        width: cardW,
                        height: cardH,
                        child: SkinCardWidget(
                          key: ValueKey(skinCards[i].id),
                          skinCard: skinCards[i],
                          podSkin: _podSkinForCard(skinCards[i]),
                          onOpen: _busy ? null : () => _openCard(skinCards[i]),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (skinCards.isEmpty)
              Align(
                alignment: const Alignment(0, -0.35),
                child: Text(
                  'Henüz kart yok.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.55),
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildOpenAllButton(double s) {
    return AnimatedOpacity(
      opacity: _busy ? 0.45 : 1.0,
      duration: const Duration(milliseconds: 200),
      child: _PressableImage(
        asset: '$_assetDir/btn_open_all.png',
        width: 413 * s,
        height: 103 * s,
        semanticLabel: 'Tümünü Aç',
        onTap: _busy ? null : _openAllCards,
      ),
    );
  }
}

/// Basınca hafifçe küçülen PNG buton.
class _PressableImage extends StatefulWidget {
  final String asset;
  final double width;
  final double height;
  final double hitPadding;
  final String? semanticLabel;
  final VoidCallback? onTap;

  const _PressableImage({
    required this.asset,
    required this.width,
    required this.height,
    this.hitPadding = 0,
    this.semanticLabel,
    this.onTap,
  });

  @override
  State<_PressableImage> createState() => _PressableImageState();
}

class _PressableImageState extends State<_PressableImage> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    return Semantics(
      button: true,
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onTapDown: enabled ? (_) => _setPressed(true) : null,
        onTapUp: enabled ? (_) => _setPressed(false) : null,
        onTapCancel: enabled ? () => _setPressed(false) : null,
        child: Padding(
          padding: EdgeInsets.all(widget.hitPadding),
          child: AnimatedScale(
            scale: _pressed ? 0.94 : 1.0,
            duration: const Duration(milliseconds: 110),
            curve: Curves.easeOut,
            child: Image.asset(
              widget.asset,
              width: widget.width,
              height: widget.height,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.medium,
            ),
          ),
        ),
      ),
    );
  }
}

/// Referanstaki gibi ızgara çizgileri: her satırın altında yatay çizgi,
/// dikey çizgiler yalnızca iki boş hücrenin arasında.
class _CollectionGridPainter extends CustomPainter {
  final int columns;
  final int rows;
  final int filledCount;
  final double cellWidth;
  final double cellHeight;
  final double strokeWidth;

  const _CollectionGridPainter({
    required this.columns,
    required this.rows,
    required this.filledCount,
    required this.cellWidth,
    required this.cellHeight,
    required this.strokeWidth,
  });

  static const Color _lineColor = Color(0xFF3D8DC8);

  bool _isEmpty(int row, int col) => row * columns + col >= filledCount;

  @override
  void paint(Canvas canvas, Size size) {
    final vPaint = Paint()
      ..color = _lineColor.withValues(alpha: 0.42)
      ..strokeWidth = strokeWidth;

    for (var r = 0; r < rows; r++) {
      final top = r * cellHeight;
      final bottom = top + cellHeight;

      for (var c = 1; c < columns; c++) {
        if (_isEmpty(r, c - 1) && _isEmpty(r, c)) {
          final x = c * cellWidth;
          canvas.drawLine(Offset(x, top), Offset(x, bottom), vPaint);
        }
      }

      // Yatay çizgi: kenarlara doğru sönümlenir.
      final y = bottom;
      final hPaint = Paint()
        ..strokeWidth = strokeWidth
        ..shader =
            LinearGradient(
              colors: [
                _lineColor.withValues(alpha: 0.0),
                _lineColor.withValues(alpha: 0.45),
                _lineColor.withValues(alpha: 0.45),
                _lineColor.withValues(alpha: 0.0),
              ],
              stops: const [0.0, 0.08, 0.92, 1.0],
            ).createShader(
              Rect.fromLTWH(
                -cellWidth * 0.1,
                y - 1,
                size.width + cellWidth * 0.2,
                2,
              ),
            );
      canvas.drawLine(
        Offset(-cellWidth * 0.1, y),
        Offset(size.width + cellWidth * 0.1, y),
        hPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CollectionGridPainter old) {
    return old.columns != columns ||
        old.rows != rows ||
        old.filledCount != filledCount ||
        old.cellWidth != cellWidth ||
        old.cellHeight != cellHeight ||
        old.strokeWidth != strokeWidth;
  }
}
