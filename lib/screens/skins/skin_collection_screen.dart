import 'dart:async';

import 'package:flutter/material.dart';
import 'package:pod_fighter/widgets/skin_widget/skin_card_open_animation_widget.dart';

import '../../models/skin_models.dart';
import '../../services/storage_service.dart';
import '../../widgets/skin_widget/grid_lines_painter.dart';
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
          content: Text('$total kart acildi! Skinler koleksiyona eklendi.'),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color.fromARGB(255, 17, 41, 113),
                  Color.fromARGB(255, 23, 31, 66),
                  Color.fromARGB(255, 13, 22, 48),
                ],
              ),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 24,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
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
                        const SizedBox(width: 16),
                        const Text(
                          'Skin Koleksiyonu',
                          style: TextStyle(
                            fontSize: 20,
                            color: Colors.white,
                            letterSpacing: 2,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: IgnorePointer(
                              child: CustomPaint(
                                painter: GridLinesPainter(
                                  crossAxisCount: 5,
                                  crossAxisSpacing: 5.0,
                                  mainAxisSpacing: 6.0,
                                  childAspectRatio: 1,
                                ),
                              ),
                            ),
                          ),
                          skinCards.isEmpty
                              ? const Center(
                                  child: Text(
                                    'Henuz kart yok.',
                                    style: TextStyle(color: Colors.white38),
                                  ),
                                )
                              : GridView.builder(
                                  gridDelegate:
                                      const SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: 5,
                                        crossAxisSpacing: 5,
                                        mainAxisSpacing: 10,
                                      ),
                                  itemCount: skinCards.length,
                                  itemBuilder: (context, index) {
                                    final card = skinCards[index];
                                    final podSkin = _podSkinForCard(card);
                                    return Center(
                                      child: SkinCardWidget(
                                        skinCard: card,
                                        podSkin: podSkin,
                                        onOpen: () => _openCard(card),
                                      ),
                                    );
                                  },
                                ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (skinCards.isNotEmpty)
            Positioned(
              bottom: 40,
              right: 40,
              child: GestureDetector(
                onTap: (_batchMode || _animatingCard != null)
                    ? null
                    : _openAllCards,
                child: AnimatedOpacity(
                  opacity: (_batchMode || _animatingCard != null) ? 0.4 : 1.0,
                  duration: const Duration(milliseconds: 200),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          const Color(0xFF1A3A6A).withValues(alpha: 0.95),
                          const Color(0xFF0D2040).withValues(alpha: 0.98),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0xFF39D2FF).withValues(alpha: 0.6),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(
                            0xFF39D2FF,
                          ).withValues(alpha: 0.25),
                          blurRadius: 16,
                          spreadRadius: 1,
                        ),
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.4),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.card_giftcard_rounded,
                          color: Color(0xFF39D2FF),
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'Tümünü Aç',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                            shadows: [
                              Shadow(color: Color(0xFF39D2FF), blurRadius: 6),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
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
}
