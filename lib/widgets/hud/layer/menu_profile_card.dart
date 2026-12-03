import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pod_fighter/models/player_profile.dart';
import 'package:pod_fighter/models/skin_models.dart';
import 'package:pod_fighter/services/storage_service.dart';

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

  @override
  Widget build(BuildContext context) {
    final previewSkin = podSkinById(_selectedAvatarId);

    return Container(
      decoration: const BoxDecoration(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF102547), Color(0xFF081225), Color(0xFF050C18)],
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            12,
            20,
            20 + MediaQuery.of(context).viewInsets.bottom,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 52,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Profil Merkezi',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _saving
                          ? null
                          : () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close, color: Colors.white70),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Skin Collection ekraninda actigin podlari burada avatar olarak kullanabilirsin.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.72),
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    if (widget.onOpenCollection != null)
                      _SheetActionButton(
                        label: 'Skin Collection',
                        icon: Icons.collections,
                        onTap: _saving ? null : _openCollection,
                      ),
                    if (widget.onOpenFleet != null)
                      _SheetActionButton(
                        label: 'Pod Filosu',
                        icon: Icons.rocket_launch,
                        onTap: _saving ? null : _openFleet,
                      ),
                    if (widget.onOpenStoryInfo != null)
                      _SheetActionButton(
                        label: 'Bilgi',
                        icon: Icons.info_outline,
                        onTap: _saving ? null : _openStoryInfo,
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    color: Colors.white.withValues(alpha: 0.05),
                    border: Border.all(color: Colors.white10),
                  ),
                  child: Row(
                    children: [
                      _AvatarOrb(
                        assetPath: previewSkin.assetPath,
                        size: 88,
                        accentColor: const Color(0xFF39D2FF),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _nameController.text.trim().isEmpty
                                  ? StorageService.defaultPlayerName
                                  : _nameController.text.trim(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              previewSkin.name,
                              style: TextStyle(
                                color: Colors.cyanAccent.withValues(
                                  alpha: 0.84,
                                ),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _ProfileMetricChip(
                                  label: 'LVL',
                                  value: '${widget.profile.level}',
                                  accentColor: const Color(0xFF39D2FF),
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
                const Text(
                  'Pilot Adi',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _nameController,
                  enabled: !_saving,
                  textCapitalization: TextCapitalization.words,
                  inputFormatters: [LengthLimitingTextInputFormatter(20)],
                  style: const TextStyle(color: Colors.white),
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Uzay Pilotu',
                    hintStyle: TextStyle(
                      color: Colors.white.withValues(alpha: 0.35),
                    ),
                    filled: true,
                    fillColor: Colors.white.withValues(alpha: 0.05),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: BorderSide(color: Colors.white10),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: BorderSide(color: Colors.white10),
                    ),
                    focusedBorder: const OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(18)),
                      borderSide: BorderSide(
                        color: Color(0xFF39D2FF),
                        width: 1.4,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Avatar Havuzu',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      '${_avatarOptions.length - 1} koleksiyon avatarin var',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.55),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final crossAxisCount = constraints.maxWidth < 360 ? 3 : 4;
                    return GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _avatarOptions.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 0.82,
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
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(18),
                              color: isSelected
                                  ? const Color(
                                      0xFF39D2FF,
                                    ).withValues(alpha: 0.12)
                                  : Colors.white.withValues(alpha: 0.05),
                              border: Border.all(
                                color: isSelected
                                    ? const Color(0xFF39D2FF)
                                    : Colors.white10,
                                width: isSelected ? 1.6 : 1,
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Expanded(
                                  child: _AvatarOrb(
                                    assetPath: option.assetPath,
                                    size: 56,
                                    accentColor: isSelected
                                        ? const Color(0xFF39D2FF)
                                        : const Color(0xFF243F67),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  option.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  isActiveSkin
                                      ? 'Aktif skin'
                                      : 'Profil avatari',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: isActiveSkin
                                        ? const Color(0xFF8DEBFF)
                                        : Colors.white38,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _saving ? null : _save,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF39D2FF),
                      foregroundColor: const Color(0xFF03101D),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                    child: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text(
                            'Profili Kaydet',
                            style: TextStyle(fontWeight: FontWeight.w800),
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

class _SheetActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onTap;

  const _SheetActionButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 18),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: const Color(0xFF8DEBFF),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
        backgroundColor: Colors.white.withValues(alpha: 0.04),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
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
