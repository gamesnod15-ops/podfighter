import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pod_fighter/models/player_profile.dart';
import 'package:pod_fighter/models/skin_models.dart';
import 'package:pod_fighter/services/storage_service.dart';
import 'package:pod_fighter/screens/menu/hangar_view.dart'
    show HangarTabPainter;

class MenuProfileAction {
  final String label;
  final String assetPath;
  final VoidCallback? onTap;
  final bool enabled;
  final bool showBadge;
  final String? badgeText;

  const MenuProfileAction({
    required this.label,
    required this.assetPath,
    this.onTap,
    this.enabled = true,
    this.showBadge = false,
    this.badgeText,
  });
}

class MenuProfileCard extends StatelessWidget {
  final PlayerProfileSnapshot? profile;
  final Animation<double> glowAnimation;
  final VoidCallback? onTap;
  final VoidCallback? onMinimize;
  final List<MenuProfileAction> actions;

  const MenuProfileCard({
    super.key,
    required this.profile,
    required this.glowAnimation,
    this.onTap,
    this.onMinimize,
    this.actions = const [],
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: glowAnimation,
      builder: (context, _) {
        final pulse = glowAnimation.value;
        final highlightOpacity = 0.18 + (pulse * 0.16);

        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xDD11254A), Color(0xCC0A1632), Color(0xCC07101F)],
            ),
            border: Border.all(
              color: Colors.cyanAccent.withValues(alpha: highlightOpacity),
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(
                  0xFF39D2FF,
                ).withValues(alpha: 0.16 + (pulse * 0.10)),
                blurRadius: 18,
                spreadRadius: 1,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: profile == null
                ? const _ProfileCardLoading()
                : _ProfileCardContent(
                    profile: profile!,
                    onOpenProfile: onTap,
                    onMinimize: onMinimize,
                    actions: actions,
                  ),
          ),
        );
      },
    );
  }
}

class PlayerProfileSheet extends StatefulWidget {
  final PlayerProfileSnapshot profile;
  final Future<void> Function(String name, String? avatarSkinId) onSave;
  final Future<void> Function()? onOpenCollection;
  final Future<void> Function()? onOpenFleet;
  final Future<void> Function()? onOpenStoryInfo;

  const PlayerProfileSheet({
    super.key,
    required this.profile,
    required this.onSave,
    this.onOpenCollection,
    this.onOpenFleet,
    this.onOpenStoryInfo,
  });

  @override
  State<PlayerProfileSheet> createState() => _PlayerProfileSheetState();
}

class _PlayerProfileSheetState extends State<PlayerProfileSheet> {
  late final TextEditingController _nameController;
  final FocusNode _nameFocus = FocusNode();
  late String _selectedAvatarId;
  List<PodSkin> _avatarOptions = [podSkinById(defaultPodSkinId)];
  String? _activeSkinId;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.profile.displayName);
    _selectedAvatarId = widget.profile.avatarSkinId;
    _loadAvatarOptions();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  Future<void> _loadAvatarOptions() async {
    final ownedSkinIds = await StorageService.getOwnedPodSkins();
    final activeSkinId = await StorageService.getActiveSkin();
    final ownedSet = ownedSkinIds.toSet();
    final options = [
      podSkinById(defaultPodSkinId),
      ...allPodSkins().where((skin) => ownedSet.contains(skin.id)),
    ];

    if (!mounted) return;
    setState(() {
      _avatarOptions = options;
      _activeSkinId = (activeSkinId == null || activeSkinId.isEmpty)
          ? null
          : activeSkinId;
      if (!_avatarOptions.any((skin) => skin.id == _selectedAvatarId)) {
        _selectedAvatarId = defaultPodSkinId;
      }
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);

    final safeName = _nameController.text.trim().isEmpty
        ? StorageService.defaultPlayerName
        : _nameController.text.trim();
    final avatarSkinId = _selectedAvatarId;

    try {
      await widget.onSave(safeName, avatarSkinId);
      if (!mounted) return;
      Navigator.of(context).pop();
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _openCollection() async {
    if (widget.onOpenCollection == null) return;
    Navigator.of(context).pop();
    await widget.onOpenCollection!.call();
  }

  Future<void> _openFleet() async {
    if (widget.onOpenFleet == null) return;
    Navigator.of(context).pop();
    await widget.onOpenFleet!.call();
  }

  Future<void> _openStoryInfo() async {
    if (widget.onOpenStoryInfo == null) return;
    Navigator.of(context).pop();
    await widget.onOpenStoryInfo!.call();
  }

  static const _cyan = Color(0xFF39C6FF);
  static const _rim = Color(0xFF26507E);

  BoxDecoration _glassBox({double radius = 18, Color? border}) => BoxDecoration(
    borderRadius: BorderRadius.circular(radius),
    gradient: const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xD9132C50), Color(0xD90A1A33)],
    ),
    border: Border.all(color: border ?? _rim, width: 1.6),
    boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 12)],
  );

  Widget _profileTab({
    required String label,
    required IconData icon,
    required VoidCallback? onTap,
    bool active = false,
  }) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          height: 46,
          child: CustomPaint(
            painter: HangarTabPainter(active: active, skew: 12),
            child: Padding(
              padding: const EdgeInsets.only(bottom: 6, left: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    icon,
                    size: 20,
                    color: active
                        ? const Color(0xFF8FE3FF)
                        : const Color(0xFFB9D3F0),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        maxLines: 1,
                        style: TextStyle(
                          color: active ? Colors.white : const Color(0xFFD5E4F7),
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final previewSkin = podSkinById(_selectedAvatarId);
    final name = _nameController.text.trim().isEmpty
        ? StorageService.defaultPlayerName
        : _nameController.text.trim();

    return Scaffold(
      backgroundColor: const Color(0xFF050B17),
      resizeToAvoidBottomInset: true,
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/hangar/hangar_bg.jpg',
              fit: BoxFit.cover,
              alignment: const Alignment(0, -0.35),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.15),
                    const Color(0xFF050B17).withValues(alpha: 0.55),
                    const Color(0xFF050B17).withValues(alpha: 0.35),
                  ],
                ),
              ),
            ),
          ),
          // Hangar platform at the bottom, as in the design
          Positioned(
            left: 0,
            right: 0,
            bottom: -20,
            child: IgnorePointer(
              child: Opacity(
                opacity: 0.85,
                child: Image.asset(
                  'assets/images/hangar/platform.png',
                  height: 110,
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 120),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Header
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          height: 56,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          decoration: _glassBox(radius: 16),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.person_rounded,
                                color: Color(0xFF8FE3FF),
                                size: 30,
                              ),
                              SizedBox(width: 12),
                              Text(
                                'Profil Merkezi',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 24,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 40),
                      GestureDetector(
                        onTap: _saving
                            ? null
                            : () => Navigator.of(context).pop(),
                        child: Container(
                          width: 52,
                          height: 52,
                          decoration: _glassBox(
                            radius: 12,
                            border: const Color(0xFF3A6FA6),
                          ),
                          child: const Icon(
                            Icons.close_rounded,
                            color: Colors.white,
                            size: 34,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Skin Collection ekranında açtığın podları burada avatar olarak kullanabilirsin.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.82),
                      fontSize: 14,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Tabs
                  Row(
                    children: [
                      _profileTab(
                        label: 'Skin Collection',
                        icon: Icons.collections_rounded,
                        active: true,
                        onTap: widget.onOpenCollection == null || _saving
                            ? null
                            : _openCollection,
                      ),
                      const SizedBox(width: 4),
                      _profileTab(
                        label: 'Pod Filosu',
                        icon: Icons.rocket_launch_rounded,
                        onTap: widget.onOpenFleet == null || _saving
                            ? null
                            : _openFleet,
                      ),
                      const SizedBox(width: 4),
                      _profileTab(
                        label: 'Bilgi',
                        icon: Icons.info_outline_rounded,
                        onTap: widget.onOpenStoryInfo == null || _saving
                            ? null
                            : _openStoryInfo,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Profile card
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                    decoration: _glassBox(
                      radius: 20,
                      border: const Color(0xFF2E5F93),
                    ),
                    child: Row(
                      children: [
                        _AvatarOrb(
                          assetPath: previewSkin.assetPath,
                          size: 104,
                          accentColor: _cyan,
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 22,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  _pencil(() => _nameFocus.requestFocus()),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                previewSkin.name,
                                style: const TextStyle(
                                  color: Color(0xFFFFC93C),
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  _ProfileMetricChip(
                                    label: 'LVL',
                                    value: '${widget.profile.level}',
                                    accentColor: _cyan,
                                  ),
                                  Container(
                                    width: 1.5,
                                    height: 24,
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                    ),
                                    color: Colors.white24,
                                  ),
                                  _ProfileMetricChip(
                                    label: 'EXP',
                                    value: _formatCompactNumber(
                                      widget.profile.totalExperience,
                                    ),
                                    accentColor: const Color(0xFF78FFA6),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Pilot name
                  const Row(
                    children: [
                      SizedBox(width: 6),
                      Icon(
                        Icons.person_rounded,
                        color: Color(0xFF8FE3FF),
                        size: 26,
                      ),
                      SizedBox(width: 10),
                      Text(
                        'Pilot Adı',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    decoration: _glassBox(radius: 16),
                    padding: const EdgeInsets.only(left: 18, right: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _nameController,
                            focusNode: _nameFocus,
                            enabled: !_saving,
                            textCapitalization: TextCapitalization.words,
                            inputFormatters: [
                              LengthLimitingTextInputFormatter(20),
                            ],
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                            ),
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                              hintText: 'Uzay Pilotu',
                              hintStyle: TextStyle(
                                color: Colors.white.withValues(alpha: 0.35),
                              ),
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 16,
                              ),
                            ),
                          ),
                        ),
                        _pencil(() => _nameFocus.requestFocus()),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Avatar pool
                  Container(
                    decoration: _glassBox(radius: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                          decoration: const BoxDecoration(
                            border: Border(
                              bottom: BorderSide(color: Color(0x5526507E)),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.sports_motorsports_rounded,
                                color: Color(0xFF8FE3FF),
                                size: 24,
                              ),
                              const SizedBox(width: 10),
                              const Expanded(
                                child: Text(
                                  'Avatar Havuzu',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Text(
                                '${_avatarOptions.length} avatardan 1 tanesi seçili',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.7),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(14),
                          child: GridView.builder(
                            shrinkWrap: true,
                            padding: EdgeInsets.zero,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: _avatarOptions.length,
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 4,
                                  crossAxisSpacing: 10,
                                  mainAxisSpacing: 10,
                                  childAspectRatio: 0.88,
                                ),
                            itemBuilder: (context, index) {
                              final option = _avatarOptions[index];
                              final isSelected = option.id == _selectedAvatarId;
                              final isActiveSkin = option.id == _activeSkinId;
                              return GestureDetector(
                                onTap: _saving
                                    ? null
                                    : () => setState(
                                        () => _selectedAvatarId = option.id,
                                      ),
                                child: Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    Positioned.fill(
                                      child: AnimatedContainer(
                                        duration: const Duration(
                                          milliseconds: 180,
                                        ),
                                        padding: const EdgeInsets.fromLTRB(
                                          6,
                                          10,
                                          6,
                                          8,
                                        ),
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(
                                            14,
                                          ),
                                          gradient: LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: isSelected
                                                ? const [
                                                    Color(0xFF1A4F86),
                                                    Color(0xFF0D2A4F),
                                                  ]
                                                : const [
                                                    Color(0xFF15253D),
                                                    Color(0xFF0C1628),
                                                  ],
                                          ),
                                          border: Border.all(
                                            color: isSelected
                                                ? _cyan
                                                : const Color(0xFF263B58),
                                            width: isSelected ? 2.2 : 1.2,
                                          ),
                                          boxShadow: isSelected
                                              ? const [
                                                  BoxShadow(
                                                    color: Color(0x6639C6FF),
                                                    blurRadius: 12,
                                                  ),
                                                ]
                                              : const [],
                                        ),
                                        child: Column(
                                          children: [
                                            Expanded(
                                              child: Image.asset(
                                                option.assetPath,
                                                fit: BoxFit.contain,
                                                errorBuilder: (c, e, s) =>
                                                    const Icon(
                                                      Icons
                                                          .rocket_launch_rounded,
                                                      color: _cyan,
                                                    ),
                                              ),
                                            ),
                                            const SizedBox(height: 6),
                                            Text(
                                              option.name,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                color: isSelected
                                                    ? const Color(0xFFFFC93C)
                                                    : Colors.white,
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            if (isActiveSkin)
                                              const Text(
                                                'Aktif',
                                                style: TextStyle(
                                                  color: Color(0xFF8DEBFF),
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    if (isSelected)
                                      Positioned(
                                        right: -6,
                                        top: -6,
                                        child: Container(
                                          width: 26,
                                          height: 26,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: const Color(0xFF1E8FE0),
                                            border: Border.all(
                                              color: Colors.white,
                                              width: 2,
                                            ),
                                          ),
                                          child: const Icon(
                                            Icons.check_rounded,
                                            color: Colors.white,
                                            size: 16,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  // Save
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: GestureDetector(
                      onTap: _saving ? null : _save,
                      child: Container(
                        height: 62,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          gradient: const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0xFF3AA8F0), Color(0xFF136BC2)],
                          ),
                          border: Border.all(
                            color: const Color(0xFF8ED8FF),
                            width: 1.6,
                          ),
                          boxShadow: const [
                            BoxShadow(color: Color(0x662A9BFF), blurRadius: 18),
                          ],
                        ),
                        child: Center(
                          child: _saving
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.save_rounded,
                                      color: Colors.white,
                                      size: 30,
                                    ),
                                    SizedBox(width: 14),
                                    Text(
                                      'Profili Kaydet',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 22,
                                        fontWeight: FontWeight.w800,
                                        shadows: [
                                          Shadow(
                                            color: Colors.black38,
                                            blurRadius: 4,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _pencil(VoidCallback onTap) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(9),
        color: const Color(0xFF12294A),
        border: Border.all(color: const Color(0xFF3A6FA6), width: 1.4),
      ),
      child: const Icon(Icons.edit_rounded, color: Colors.white, size: 20),
    ),
  );
}

class _ProfileCardContent extends StatelessWidget {
  final PlayerProfileSnapshot profile;
  final VoidCallback? onOpenProfile;
  final VoidCallback? onMinimize;
  final List<MenuProfileAction> actions;

  const _ProfileCardContent({
    required this.profile,
    required this.onOpenProfile,
    required this.onMinimize,
    required this.actions,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 330;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: onOpenProfile,
                    borderRadius: BorderRadius.circular(999),
                    child: _AvatarOrb(
                      assetPath: profile.avatarAssetPath,
                      size: compact ? 72 : 82,
                      accentColor: const Color(0xFF39D2FF),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        profile.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: compact ? 18 : 20,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.3,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        profile.avatarName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.cyanAccent.withValues(alpha: 0.82),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Uzay araci gorevde',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.45),
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (onOpenProfile != null)
                          _ProfileIconButton(
                            icon: Icons.edit_outlined,
                            onTap: onOpenProfile!,
                          ),
                        if (onMinimize != null) ...[
                          const SizedBox(width: 8),
                          _ProfileIconButton(
                            icon: Icons.unfold_less_rounded,
                            onTap: onMinimize!,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 8),
                    _ProfileGoldPill(amount: profile.gold),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Text(
                  'Level ${profile.level}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.2,
                  ),
                ),
                const Spacer(),
                Text(
                  '${profile.levelExperience} / ${profile.experienceToNextLevel}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                minHeight: 10,
                value: profile.levelProgress,
                backgroundColor: Colors.white.withValues(alpha: 0.08),
                valueColor: const AlwaysStoppedAnimation<Color>(
                  Color(0xFF39D2FF),
                ),
              ),
            ),
            if (actions.isNotEmpty) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  for (var index = 0; index < actions.length; index++) ...[
                    if (index > 0) const SizedBox(width: 8),
                    Expanded(
                      child: _ProfileActionButton(action: actions[index]),
                    ),
                  ],
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}

class MenuProfileCompactAvatar extends StatelessWidget {
  final PlayerProfileSnapshot? profile;
  final Animation<double> glowAnimation;
  final Animation<double> floatAnimation;
  final VoidCallback? onTap;

  const MenuProfileCompactAvatar({
    super.key,
    required this.profile,
    required this.glowAnimation,
    required this.floatAnimation,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([glowAnimation, floatAnimation]),
      builder: (context, _) {
        final offsetY = (0.5 - floatAnimation.value) * 5.0;
        final accent = const Color(0xFF39D2FF);

        return Transform.translate(
          offset: Offset(0, offsetY),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(999),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _AvatarOrb(
                        assetPath:
                            profile?.avatarAssetPath ?? defaultAvatarAssetPath,
                        size: 78,
                        accentColor: accent,
                        hideGlow: true,
                      ),
                      if (profile != null) ...[
                        const SizedBox(height: 4),
                        _ProfileGoldPill(amount: profile!.gold),
                      ],
                    ],
                  ),
                  const SizedBox(width: 10),
                  const _CompactProfileBubble(),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _CompactProfileBubble extends StatelessWidget {
  const _CompactProfileBubble();

  @override
  Widget build(BuildContext context) {
    const bubbleColor = Colors.white;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          constraints: const BoxConstraints(maxWidth: 148),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: bubbleColor.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.black.withValues(alpha: 0.08)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.14),
                blurRadius: 14,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: const Text(
            'Profil ve Filoyu\nOzellestir',
            style: TextStyle(
              color: Color(0xFF18243A),
              fontSize: 12,
              fontWeight: FontWeight.w700,
              height: 1.25,
            ),
          ),
        ),
        Positioned(
          left: -6,
          top: 22,
          child: Transform.rotate(
            angle: math.pi / 4,
            child: Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                color: bubbleColor.withValues(alpha: 0.92),
                border: Border.all(color: Colors.black.withValues(alpha: 0.08)),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ProfileCardLoading extends StatelessWidget {
  const _ProfileCardLoading();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 74,
          height: 74,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.08),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: List.generate(
              4,
              (index) => Padding(
                padding: EdgeInsets.only(bottom: index == 3 ? 0 : 10),
                child: Container(
                  height: index == 0 ? 18 : 12,
                  width: index == 0
                      ? 130
                      : index == 1
                      ? 88
                      : double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _AvatarOrb extends StatelessWidget {
  final String assetPath;
  final double size;
  final Color accentColor;
  final bool hideGlow;

  const _AvatarOrb({
    required this.assetPath,
    required this.size,
    required this.accentColor,
    this.hideGlow = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.12),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            accentColor.withValues(alpha: hideGlow ? 0.10 : 0.26),
            const Color(0xFF0B1730),
            const Color(0xFF050B15),
          ],
        ),
        border: Border.all(
          color: accentColor.withValues(alpha: hideGlow ? 0.40 : 0.55),
          width: 1.4,
        ),
        boxShadow: hideGlow
            ? const []
            : [
                BoxShadow(
                  color: accentColor.withValues(alpha: 0.22),
                  blurRadius: 16,
                  spreadRadius: 1,
                ),
              ],
      ),
      child: Image.asset(
        assetPath,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) => Icon(
          Icons.rocket_launch_rounded,
          color: accentColor,
          size: size * 0.42,
        ),
      ),
    );
  }
}

class _ProfileGoldPill extends StatelessWidget {
  final num amount;

  const _ProfileGoldPill({required this.amount});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset('assets/images/coin.png', width: 18, height: 18),
          const SizedBox(width: 7),
          Text(
            _formatCompactNumber(amount),
            style: const TextStyle(
              color: Color(0xFFFFD166),
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _ProfileIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Ink(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.05),
            border: Border.all(color: Colors.white10),
          ),
          child: Icon(icon, color: Colors.white70, size: 18),
        ),
      ),
    );
  }
}

class _ProfileActionButton extends StatelessWidget {
  final MenuProfileAction action;

  const _ProfileActionButton({required this.action});

  @override
  Widget build(BuildContext context) {
    final isEnabled = action.enabled && action.onTap != null;

    return Opacity(
      opacity: isEnabled ? 1 : 0.5,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isEnabled ? action.onTap : null,
          borderRadius: BorderRadius.circular(16),
          child: Ink(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white10),
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Image.asset(
                      action.assetPath,
                      width: 18,
                      height: 18,
                      fit: BoxFit.contain,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        action.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                if (action.showBadge)
                  Positioned(
                    right: -4,
                    top: -6,
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: action.badgeText == null ? 0 : 4,
                        vertical: 2,
                      ),
                      constraints: BoxConstraints(
                        minWidth: action.badgeText == null ? 10 : 16,
                        minHeight: action.badgeText == null ? 10 : 16,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.redAccent,
                        shape: action.badgeText == null
                            ? BoxShape.circle
                            : BoxShape.rectangle,
                        borderRadius: action.badgeText == null
                            ? null
                            : BorderRadius.circular(999),
                      ),
                      child: action.badgeText == null
                          ? null
                          : Center(
                              child: Text(
                                action.badgeText!,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 8,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileMetricChip extends StatelessWidget {
  final String label;
  final String value;
  final Color accentColor;

  const _ProfileMetricChip({
    required this.label,
    required this.value,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: accentColor.withValues(alpha: 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              color: accentColor,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

String _formatCompactNumber(num value) {
  final absoluteValue = value.abs();
  if (absoluteValue >= 1000000) {
    return '${(value / 1000000).toStringAsFixed(1)}M';
  }
  if (absoluteValue >= 1000) {
    return '${(value / 1000).toStringAsFixed(1)}K';
  }
  if (value is double) {
    return value.toStringAsFixed(0);
  }
  return value.toString();
}
