import 'package:flutter/material.dart';
import '../../models/skin_models.dart';
import '../../services/storage_service.dart';

class SkinSelectorWidget extends StatefulWidget {
  /// Aktif skin değiştiğinde haberdar olmak için callback
  final void Function(String skinId)? onSkinChanged;

  const SkinSelectorWidget({super.key, this.onSkinChanged});

  @override
  State<SkinSelectorWidget> createState() => _SkinSelectorWidgetState();
}

class _SkinSelectorWidgetState extends State<SkinSelectorWidget> {
  List<PodSkin> _ownedSkins = [];
  String? _activeSkinId;
  bool _loading = true;

  // Kart tipi → renk eşlemesi (rozet rengi)
  static const Map<String, Color> _typeColors = {
    'normal': Color(0xFF9E9E9E),
    'elementary': Color(0xFFFFD600),
    'supernova': Color(0xFF00E676),
    'legendary': Color(0xFF448AFF),
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  // Varsayılan skin için sabit ID
  static const String _defaultSkinId = '__default__';

  Future<void> _load() async {
    final ownedIds = await StorageService.getOwnedPodSkins();
    final activeSkinId = await StorageService.getActiveSkin();

    // Tüm skinleri topla
    final allSkins = [
      ...podSkinsForCardType('normal'),
      ...podSkinsForCardType('elementary'),
      ...podSkinsForCardType('supernova'),
      ...podSkinsForCardType('legendary'),
    ];

    // Sadece sahip olunanları filtrele
    final owned = allSkins.where((s) => ownedIds.contains(s.id)).toList();

    setState(() {
      _ownedSkins = owned;
      _activeSkinId = (activeSkinId == null || activeSkinId.isEmpty)
          ? _defaultSkinId
          : activeSkinId;
      _loading = false;
    });
  }

  Future<void> _selectSkin(String skinId) async {
    if (skinId == _defaultSkinId) {
      // Varsayılan → kaydedilen skin'i temizle
      await StorageService.setActiveSkin('');
      setState(() => _activeSkinId = _defaultSkinId);
      widget.onSkinChanged?.call('');
    } else {
      await StorageService.setActiveSkin(skinId);
      setState(() => _activeSkinId = skinId);
      widget.onSkinChanged?.call(skinId);
    }
  }

  /// Bir skin'in hangi kart tipine ait olduğunu bul
  String _cardTypeForSkin(String skinId) {
    for (final type in ['normal', 'elementary', 'supernova', 'legendary']) {
      if (podSkinsForCardType(type).any((s) => s.id == skinId)) return type;
    }
    return 'normal';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Skin listesi
          if (_loading)
            const SizedBox(
              height: 72,
              child: Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.cyanAccent,
                  ),
                ),
              ),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: 0.85,
              ),
              // Varsayılan skin her zaman ilk sırada
              itemCount: _ownedSkins.length + 1,
              itemBuilder: (context, index) {
                // İlk eleman → varsayılan pod.png
                final isDefault = index == 0;
                final skinId = isDefault
                    ? _defaultSkinId
                    : _ownedSkins[index - 1].id;
                final skinAsset = isDefault
                    ? 'assets/images/pod.png'
                    : _ownedSkins[index - 1].assetPath;
                final isActive = skinId == _activeSkinId;
                final typeColor = isDefault
                    ? const Color(0xFF78909C)
                    : (_typeColors[_cardTypeForSkin(skinId)] ?? Colors.grey);

                return GestureDetector(
                  onTap: () => _selectSkin(skinId),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      color: isActive
                          ? Colors.cyanAccent.withValues(alpha: 0.15)
                          : Colors.white.withValues(alpha: 0.05),
                      border: Border.all(
                        color: isActive
                            ? Colors.cyanAccent
                            : typeColor.withValues(alpha: 0.4),
                        width: isActive ? 2 : 1,
                      ),
                      boxShadow: isActive
                          ? [
                              BoxShadow(
                                color: Colors.cyanAccent.withValues(alpha: 0.4),
                                blurRadius: 8,
                                spreadRadius: 1,
                              ),
                            ]
                          : [],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Image.asset(
                          skinAsset,
                          width: 50,
                          height: 50,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) =>
                              Icon(Icons.rocket, color: typeColor, size: 26),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
