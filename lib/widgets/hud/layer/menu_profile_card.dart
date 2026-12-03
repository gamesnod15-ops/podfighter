import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pod_fighter/models/player_profile.dart';
import 'package:pod_fighter/models/skin_models.dart';
import 'package:pod_fighter/models/pilot_avatars.dart';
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
    final ownedSet = ownedSkinIds.toSet();
    final options = [
      podSkinById(defaultPodSkinId),
      ...allPodSkins().where((skin) => ownedSet.contains(skin.id)),
    ];

    if (!mounted) return;
    setState(() {
      _avatarOptions = options;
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

  // Layout follows the Profil Merkezi mock-up 1:1 on a 941-wide design
  // canvas (the mock-up's own pixel grid), scaled to the screen width.
  static const _cyan = Color(0xFF39C6FF);
  static const _rim = Color(0xFF2A5788);
  static const double _w = 941;
  static const double _h = 1672;
  static const double _l = 44;
  static const double _cw = 853;

  BoxDecoration _glassBox({
    double radius = 18,
    Color? border,
    double width = 2.5,
  }) => BoxDecoration(
    borderRadius: BorderRadius.circular(radius),
    gradient: const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xE0142E52), Color(0xE00B1B35)],
    ),
    border: Border.all(color: border ?? _rim, width: width),
    boxShadow: const [
      BoxShadow(color: Color(0x66000000), blurRadius: 18),
      BoxShadow(color: Color(0x1A39C6FF), blurRadius: 24),
    ],
  );

  Widget _box(double l, double t, double w, double h, Widget child) =>
      Positioned(left: l, top: t, width: w, height: h, child: child);

  double _tabsTop = 313;
  double _tileAspect = 184 / 163;
  double _helmet = 128;

  Widget _profileTab({
    required double left,
    required double width,
    required String label,
    required IconData icon,
    required VoidCallback? onTap,
    bool active = false,
  }) {
    return _box(
      left,
      _tabsTop,
      width,
      84,
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: CustomPaint(
          painter: HangarTabPainter(active: active, skew: 16),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 10, left: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 40,
                  color: active
                      ? const Color(0xFF8FE3FF)
                      : const Color(0xFFCFE2F7),
                  shadows: active
                      ? const [Shadow(color: Color(0xCC39C6FF), blurRadius: 12)]
                      : null,
                ),
                const SizedBox(width: 16),
                Text(
                  label,
                  maxLines: 1,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 25,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _chip(String label, String value, Color accent) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: const Color(0xFF0E2340),
        border: Border.all(color: accent.withValues(alpha: 0.35), width: 2),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: TextStyle(
              color: accent,
              fontSize: 26,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(width: 26),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final previewSkin = podSkinById(_selectedAvatarId);
    final name = _nameController.text.trim().isEmpty
        ? StorageService.defaultPlayerName
        : _nameController.text.trim();

    final mq = MediaQuery.of(context);
    final size = mq.size;
    final padTop = math.max(4.0, mq.padding.top - 40);
    final avail = size.height - padTop - mq.padding.bottom * 0.5;
    final s = math.min(size.width / _w, avail / _h);
    final extra = math.max(0.0, avail / s - _h);
    final canvasH = _h + extra;
    // One vertical flow with equal gaps between blocks; every block shares
    // the same left/right edges (_l .. _l + _cw).
    final rows = (_avatarOptions.length / 3).ceil().clamp(1, 3);
    const tileW = (_cw - 30 - 22 - 2 * 22) / 3;
    const minTileH = tileW * 163 / 184;
    const poolChrome = 72.0 + 28 + 26;
    final minPoolH = poolChrome + rows * minTileH + (rows - 1) * 20;
    const blocks = 88.0 + 84 + 84 + 256 + 134 + 94; // + pool
    const platformH = 190.0;
    const gap = 26.0;
    // Gaps stay small; all spare height goes into the panels themselves.
    final spare = math.max(
      0.0,
      canvasH - 28 - blocks - minPoolH - platformH - gap * 5.2 - 8,
    );
    final cardH = 256 + spare * 0.3;
    final cardIn = (cardH - 256) / 2; // keeps the card content centred
    final poolH = minPoolH + spare * 0.7;
    final tileH = (poolH - poolChrome - (rows - 1) * 20) / rows;
    _tileAspect = tileW / tileH;
    _helmet = math.min(tileH * 0.58, 175.0);
    const hdrTop = 28.0;
    const descTop = hdrTop + 88 + gap * 0.6;
    const tabsTop = descTop + 84 + gap * 0.6;
    const cardTop0 = tabsTop + 84 + gap;
    final cardTop = cardTop0 + cardIn;
    final nameTop = cardTop0 + cardH + gap;
    final poolTop = nameTop + 134 + gap;
    final saveTop = poolTop + poolH + gap;
    _tabsTop = tabsTop;

    return Scaffold(
      backgroundColor: const Color(0xFF050B17),
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          // Background scene shifted up so the planet sits in the top-right
          // corner, as in the design.
          Positioned(
            left: 0,
            right: 0,
            top: math.min(
              -(400 + 330) * size.width / _w,
              size.height - 2472 * size.width / _w,
            ),
            height: 2472 * size.width / _w,
            child: Image.asset(
              'assets/images/hangar/hangar_bg.jpg',
              fit: BoxFit.fill,
            ),
          ),
          Positioned.fill(
            child: ColoredBox(
              color: const Color(0xFF040A16).withValues(alpha: 0.35),
            ),
          ),
          Positioned(
            left: (size.width - _w * s) / 2,
            top: padTop,
            width: _w * s,
            height: canvasH * s,
            child: FittedBox(
              fit: BoxFit.fill,
              child: SizedBox(
                width: _w,
                height: canvasH,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // Hangar platform at the bottom
                    Positioned(
                      left: 160,
                      width: 620,
                      bottom: -30,
                      height: platformH + 30,
                      child: IgnorePointer(
                        child: Image.asset(
                          'assets/images/hangar/platform.png',
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                    // Header plate
                    _box(
                      _l,
                      hdrTop,
                      470,
                      88,
                      Container(
                        padding: const EdgeInsets.only(left: 32),
                        decoration: _glassBox(radius: 22),
                        child: const Row(
                          children: [
                            Icon(
                              Icons.person_rounded,
                              color: Color(0xFF8FE3FF),
                              size: 56,
                            ),
                            SizedBox(width: 22),
                            Text(
                              'Profil Merkezi',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 42,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Close
                    _box(
                      _l + _cw - 88,
                      hdrTop,
                      88,
                      88,
                      GestureDetector(
                        onTap: _saving
                            ? null
                            : () => Navigator.of(context).pop(),
                        child: Container(
                          decoration: _glassBox(
                            radius: 14,
                            border: const Color(0xFF3A74AE),
                          ),
                          child: const Icon(
                            Icons.close_rounded,
                            color: Colors.white,
                            size: 58,
                          ),
                        ),
                      ),
                    ),
                    // Description
                    _box(
                      _l,
                      descTop,
                      _cw,
                      84,
                      Text(
                        'Skin Collection ekranında açtığın podları burada avatar olarak kullanabilirsin.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 25,
                          height: 1.5,
                        ),
                      ),
                    ),
                    // Tabs
                    _profileTab(
                      left: _l,
                      width: 304,
                      label: 'Skin Collection',
                      icon: Icons.collections_rounded,
                      active: true,
                      onTap: widget.onOpenCollection == null || _saving
                          ? null
                          : _openCollection,
                    ),
                    _profileTab(
                      left: _l + 304 + 14,
                      width: 270,
                      label: 'Pod Filosu',
                      icon: Icons.rocket_launch_rounded,
                      onTap: widget.onOpenFleet == null || _saving
                          ? null
                          : _openFleet,
                    ),
                    _profileTab(
                      left: _l + 304 + 14 + 270 + 14,
                      width: _cw - 304 - 14 - 270 - 14,
                      label: 'Bilgi',
                      icon: Icons.info_outline_rounded,
                      onTap: widget.onOpenStoryInfo == null || _saving
                          ? null
                          : _openStoryInfo,
                    ),
                    // Profile card
                    _box(
                      _l,
                      cardTop0,
                      _cw,
                      cardH,
                      Container(
                        decoration: _glassBox(
                          radius: 30,
                          border: const Color(0xFF2F649B),
                        ),
                        child: CustomPaint(painter: _CardCornerPainter()),
                      ),
                    ),
                    // Avatar portrait with glowing ring
                    _box(
                      _l + 50,
                      cardTop + 26,
                      204,
                      204,
                      Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFF0A1830),
                          border: Border.all(
                            color: const Color(0xFF3CC8FF),
                            width: 5,
                          ),
                          boxShadow: const [
                            BoxShadow(color: Color(0x9939C6FF), blurRadius: 22),
                          ],
                        ),
                        padding: const EdgeInsets.all(6),
                        child: ClipOval(
                          child: Image.asset(
                            PilotAvatars.portraitFor(previewSkin.id),
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    ),
                    _box(
                      _l + 296,
                      cardTop + 33,
                      230,
                      56,
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 40,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    _box(
                      _l + 536,
                      cardTop + 36,
                      50,
                      48,
                      _pencil(() => _nameFocus.requestFocus()),
                    ),
                    _box(
                      _l + 298,
                      cardTop + 88,
                      400,
                      42,
                      Text(
                        previewSkin.name,
                        style: const TextStyle(
                          color: Color(0xFFFFC93C),
                          fontSize: 30,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    _box(
                      _l + 298,
                      cardTop + 142,
                      180,
                      62,
                      _chip('LVL', '${widget.profile.level}', _cyan),
                    ),
                    _box(
                      _l + 503,
                      cardTop + 153,
                      2,
                      40,
                      Container(color: Colors.white24),
                    ),
                    _box(
                      _l + 531,
                      cardTop + 142,
                      200,
                      62,
                      _chip(
                        'EXP',
                        _formatCompactNumber(widget.profile.totalExperience),
                        const Color(0xFF78FFA6),
                      ),
                    ),
                    // Pilot name
                    _box(
                      _l + 10,
                      nameTop,
                      400,
                      48,
                      const Row(
                        children: [
                          Icon(
                            Icons.person_rounded,
                            color: Color(0xFF8FE3FF),
                            size: 46,
                          ),
                          SizedBox(width: 18),
                          Text(
                            'Pilot Adı',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 30,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _box(
                      _l,
                      nameTop + 58,
                      _cw,
                      76,
                      Container(
                        decoration: _glassBox(radius: 16),
                        padding: const EdgeInsets.only(left: 44, right: 18),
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
                                  fontSize: 30,
                                ),
                                onChanged: (_) => setState(() {}),
                                decoration: InputDecoration(
                                  hintText: 'Uzay Pilotu',
                                  hintStyle: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.35),
                                  ),
                                  border: InputBorder.none,
                                  isCollapsed: true,
                                ),
                              ),
                            ),
                            SizedBox(
                              width: 50,
                              height: 46,
                              child: _pencil(() => _nameFocus.requestFocus()),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Avatar pool
                    _box(
                      _l,
                      poolTop,
                      _cw,
                      poolH,
                      Container(
                        decoration: _glassBox(radius: 26),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(
                              height: 72,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                              ),
                              decoration: const BoxDecoration(
                                borderRadius: BorderRadius.vertical(
                                  top: Radius.circular(24),
                                ),
                                color: Color(0x33112C52),
                                border: Border(
                                  bottom: BorderSide(
                                    color: Color(0x66305E92),
                                    width: 2,
                                  ),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.sports_motorsports_rounded,
                                    color: Color(0xFF8FE3FF),
                                    size: 42,
                                  ),
                                  const SizedBox(width: 22),
                                  const Expanded(
                                    child: Text(
                                      'Avatar Havuzu',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 28,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '${_avatarOptions.length} koleksiyondan 1 tanesi seçili',
                                    style: TextStyle(
                                      color: Colors.white.withValues(
                                        alpha: 0.78,
                                      ),
                                      fontSize: 21,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              child: GridView.builder(
                                padding: const EdgeInsets.fromLTRB(
                                  30,
                                  28,
                                  22,
                                  24,
                                ),
                                itemCount: _avatarOptions.length,
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: 3,
                                      crossAxisSpacing: 22,
                                      mainAxisSpacing: 20,
                                      childAspectRatio: _tileAspect,
                                    ),
                                itemBuilder: (context, index) {
                                  final option = _avatarOptions[index];
                                  final sel = option.id == _selectedAvatarId;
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
                                            decoration: BoxDecoration(
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                              gradient: LinearGradient(
                                                begin: Alignment.topCenter,
                                                end: Alignment.bottomCenter,
                                                colors: sel
                                                    ? const [
                                                        Color(0xFF17497E),
                                                        Color(0xFF0D2D55),
                                                      ]
                                                    : const [
                                                        Color(0xFF14263F),
                                                        Color(0xFF0C1A2E),
                                                      ],
                                              ),
                                              border: Border.all(
                                                color: sel
                                                    ? const Color(0xFF4FD2FF)
                                                    : const Color(0xFF2A4364),
                                                width: sel ? 3.5 : 2,
                                              ),
                                              boxShadow: sel
                                                  ? const [
                                                      BoxShadow(
                                                        color: Color(
                                                          0x8839C6FF,
                                                        ),
                                                        blurRadius: 18,
                                                      ),
                                                    ]
                                                  : const [],
                                            ),
                                            child: Column(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                SizedBox(
                                                  width: _helmet,
                                                  height: _helmet,
                                                  child: Image.asset(
                                                    PilotAvatars.helmetFor(
                                                      option.id,
                                                    ),
                                                    fit: BoxFit.contain,
                                                  ),
                                                ),
                                                const SizedBox(height: 12),
                                                Padding(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 8,
                                                      ),
                                                  child: FittedBox(
                                                    fit: BoxFit.scaleDown,
                                                    child: Text(
                                                      option.id ==
                                                              defaultPodSkinId
                                                          ? 'Standart'
                                                          : option.name,
                                                      maxLines: 1,
                                                      style: TextStyle(
                                                        color: sel
                                                            ? const Color(
                                                                0xFFFFC93C,
                                                              )
                                                            : Colors.white,
                                                        fontSize: 27,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        if (sel)
                                          Positioned(
                                            right: -6,
                                            top: -10,
                                            child: Container(
                                              width: 46,
                                              height: 46,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: const Color(0xFF1E8FE0),
                                                border: Border.all(
                                                  color: Colors.white,
                                                  width: 3,
                                                ),
                                              ),
                                              child: const Icon(
                                                Icons.check_rounded,
                                                color: Colors.white,
                                                size: 30,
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
                    ),
                    // Save
                    _box(
                      _l + 20,
                      saveTop,
                      _cw - 40,
                      94,
                      GestureDetector(
                        onTap: _saving ? null : _save,
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(22),
                            gradient: const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0xFF2E9BE8), Color(0xFF1262B6)],
                            ),
                            border: Border.all(
                              color: const Color(0xFF7FD3FF),
                              width: 3,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x772A9BFF),
                                blurRadius: 24,
                              ),
                            ],
                          ),
                          child: Center(
                            child: _saving
                                ? const SizedBox(
                                    width: 40,
                                    height: 40,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 4,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.save_rounded,
                                        color: Color(0xFFDDF3FF),
                                        size: 54,
                                      ),
                                      SizedBox(width: 30),
                                      Text(
                                        'Profili Kaydet',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 40,
                                          fontWeight: FontWeight.w800,
                                          shadows: [
                                            Shadow(
                                              color: Colors.black38,
                                              blurRadius: 6,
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
          ),
        ],
      ),
    );
  }

  Widget _pencil(VoidCallback onTap) => GestureDetector(
    onTap: onTap,
    child: Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: const Color(0xFF12294A),
        border: Border.all(color: const Color(0xFF3A74AE), width: 2),
      ),
      child: const Icon(Icons.edit_rounded, color: Colors.white, size: 30),
    ),
  );
}

/// Light diagonal stripes in the card's bottom-right corner (mock-up detail).
class _CardCornerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xFF3CC8FF)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i < 3; i++) {
      final o = 18.0 + i * 16;
      p.color = const Color(0xFF3CC8FF).withValues(alpha: 0.75 - i * 0.2);
      canvas.drawLine(
        Offset(size.width - o - 40, size.height - 6),
        Offset(size.width - 6, size.height - o - 40),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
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
