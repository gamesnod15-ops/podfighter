import 'package:flutter/material.dart';
import '../../models/skin_models.dart';

/// Koleksiyon ızgarasındaki kapalı skin kartı.
/// Görsel, nadirliğe göre neon çerçeveli hazır kart PNG'sidir
/// (assets/images/skin-collection/card_*.png).
class SkinCardWidget extends StatefulWidget {
  final SkinCard skinCard;
  final PodSkin podSkin;
  final VoidCallback? onOpen;

  const SkinCardWidget({
    super.key,
    required this.skinCard,
    required this.podSkin,
    this.onOpen,
  });

  /// Kart PNG'lerinin oranı (132x168).
  static const double aspectRatio = 132 / 168;

  static String assetForType(String cardType) {
    switch (cardType) {
      case 'elementary':
        return 'assets/images/skin-collection/card_gold.png';
      case 'legendary':
        return 'assets/images/skin-collection/card_blue.png';
      case 'supernova':
        return 'assets/images/skin-collection/card_green.png';
      case 'normal':
      default:
        return 'assets/images/skin-collection/card_gray.png';
    }
  }

  @override
  State<SkinCardWidget> createState() => _SkinCardWidgetState();
}

class _SkinCardWidgetState extends State<SkinCardWidget> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = !widget.skinCard.isOpened && widget.onOpen != null;
    return GestureDetector(
      onTap: enabled ? widget.onOpen : null,
      onTapDown: enabled ? (_) => _setPressed(true) : null,
      onTapUp: enabled ? (_) => _setPressed(false) : null,
      onTapCancel: enabled ? () => _setPressed(false) : null,
      child: AnimatedScale(
        scale: _pressed ? 0.93 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: AspectRatio(
          aspectRatio: SkinCardWidget.aspectRatio,
          child: Image.asset(
            SkinCardWidget.assetForType(widget.skinCard.cardType),
            fit: BoxFit.contain,
            filterQuality: FilterQuality.medium,
          ),
        ),
      ),
    );
  }
}
