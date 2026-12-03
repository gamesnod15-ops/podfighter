import 'package:flutter/material.dart';
import '../../models/skin_models.dart';

class SkinCardWidget extends StatelessWidget {
  final SkinCard skinCard;
  final PodSkin podSkin;
  final VoidCallback? onOpen;

  const SkinCardWidget({
    super.key,
    required this.skinCard,
    required this.podSkin,
    this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    String cardAsset;
    switch (skinCard.cardType) {
      case 'elementary':
        cardAsset = 'assets/images/skin/cards/card-yellow.png';
        break;
      case 'legendary':
        cardAsset = 'assets/images/skin/cards/card-blue.png';
        break;
      case 'supernova':
        cardAsset = 'assets/images/skin/cards/card-green.png';
        break;
      case 'normal':
        cardAsset = 'assets/images/skin/cards/card-gray.png';
        break;
      default:
        cardAsset = 'assets/images/skin/cards/card-gray.png';
    }
    final Color glowColor;
    switch (skinCard.cardType) {
      case 'elementary':
        glowColor = const Color(0xFFFFD700); // altın sarısı
        break;
      case 'legendary':
        glowColor = const Color(0xFF4FC3F7); // parlak mavi
        break;
      case 'supernova':
        glowColor = const Color(0xFF66FF99); // parlak yeşil
        break;
      default:
        glowColor = const Color(0xFFB0BEC5); // gümüş/gri
    }

    return GestureDetector(
      onTap: skinCard.isOpened ? null : onOpen,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: glowColor.withValues(alpha: 0.35),
              blurRadius: 5,
              spreadRadius: 1,
            ),
            BoxShadow(
              color: glowColor.withValues(alpha: 0.15),
              blurRadius: 12,
              spreadRadius: 4,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.asset(cardAsset, fit: BoxFit.contain),
        ),
      ),
    );
  }
}
