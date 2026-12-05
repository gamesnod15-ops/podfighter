import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:pod_fighter/models/sector_model.dart';
import 'package:pod_fighter/services/storage_service.dart';

/// Galaktik Yolculuk: 6 gezegenlik sektör haritası.
///
/// Tasarım, Galaktik_Yolculuk_PNG_Assets.zip'teki 941 px genişliğindeki
/// referans ekrana göre çizilir (u = genişlik / 941). Haritadaki gezegen
/// konumları 928 x 900'lük bir harita ızgarasında tanımlıdır ve ekran
/// boyuna göre dikeyde yayılır. Tüm yazılar koddan gelir.
const String _a = 'assets/images/galactic-journey';

class SectorJourneyScreen extends StatefulWidget {
  const SectorJourneyScreen({super.key});

  @override
  State<SectorJourneyScreen> createState() => _SectorJourneyScreenState();
}

enum _NodeState { done, active, locked }

class _SectorJourneyScreenState extends State<SectorJourneyScreen>
    with TickerProviderStateMixin {
  late final AnimationController _pulse;
  late final AnimationController _fade;

  double _km = 0;
  List<int> _done = [];
  int _active = 0;
  int _selected = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
    _fade = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _loadData();
  }

  Future<void> _loadData() async {
    final km = await StorageService.getKumulatifMesafe();
    final done = await StorageService.getTamamlananSektorler();
    if (!mounted) return;
    final active = getActiveSectorIndex(km);
    setState(() {
      _km = km;
      _done = done;
      _active = active;
      _selected = _stateOf(active) == _NodeState.active
          ? active
          : (done.isEmpty ? 0 : done.reduce(math.max));
      _loading = false;
    });
    _fade.forward();
  }

  @override
  void dispose() {
    _pulse.dispose();
    _fade.dispose();
    super.dispose();
  }

  _NodeState _stateOf(int i) {
    if (_done.contains(i)) return _NodeState.done;
    if (i == _active) return _NodeState.active;
    return _NodeState.locked;
  }

  // ─────────────────────────────────────────────
  // Ekran
  // ─────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF050A1E),
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              '$_a/bg_map.jpg',
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
            ),
          ),
          SafeArea(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(color: Colors.cyanAccent),
                  )
                : FadeTransition(
                    opacity: _fade,
                    child: LayoutBuilder(
                      builder: (context, box) {
                        final cw = math.min(box.maxWidth, 620.0);
                        final u = cw / 941;
                        return Column(
                          children: [
                            Center(
                              child: SizedBox(
                                width: cw,
                                child: Column(
                                  children: [
                                    SizedBox(height: 14 * u),
                                    _header(u),
                                    SizedBox(height: 22 * u),
                                    _kmLine(u),
                                    SizedBox(height: 18 * u),
                                    _progressPanel(u),
                                  ],
                                ),
                              ),
                            ),
                            Expanded(child: _map()),
                            Center(
                              child: SizedBox(
                                width: cw,
                                child: Padding(
                                  padding: EdgeInsets.fromLTRB(
                                    18 * u,
                                    0,
                                    18 * u,
                                    14 * u,
                                  ),
                                  child: _infoPanel(u),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  // ── Üst bar: geri, başlık, amblem ──
  Widget _header(double u) {
    final t = u * 1.15;
    return SizedBox(
      width: double.infinity,
      height: 80 * u,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Image.asset(
            '$_a/panel_baslik_zemini.png',
            width: 530 * u,
            height: 80 * u,
            fit: BoxFit.fill,
          ),
          SizedBox(
            width: 470 * u,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'GALAKTİK YOLCULUK',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 40 * t,
                  fontWeight: FontWeight.w900,
                  fontStyle: FontStyle.italic,
                  letterSpacing: 1.2 * u,
                  shadows: [
                    Shadow(
                      color: const Color(0xFF3FD9FF).withValues(alpha: 0.7),
                      blurRadius: 12 * u,
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: 34 * u,
            child: GestureDetector(
              onTap: () => Navigator.of(context).maybePop(),
              behavior: HitTestBehavior.opaque,
              child: Image.asset(
                '$_a/button_back.png',
                width: 108 * u,
                height: 74 * u,
              ),
            ),
          ),
          Positioned(
            right: 34 * u,
            child: Image.asset(
              '$_a/icon_kartal_amblem.png',
              width: 132 * u,
              height: 70 * u,
            ),
          ),
        ],
      ),
    );
  }

  // ── "4482 km yol kat edildi" ──
  Widget _kmLine(double u) {
    final t = u * 1.2;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Flexible(
          child: Image.asset(
            '$_a/fx_yatay_isik.png',
            width: 170 * u,
            height: 12 * u,
            fit: BoxFit.fill,
          ),
        ),
        SizedBox(width: 26 * u),
        Image.asset('$_a/icon_konum.png', width: 30 * u, height: 35 * u),
        SizedBox(width: 12 * u),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: '${_km.toStringAsFixed(0)} km',
                style: const TextStyle(
                  color: Color(0xFF3FE0FF),
                  fontWeight: FontWeight.w800,
                ),
              ),
              const TextSpan(text: ' yol kat edildi'),
            ],
          ),
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.92),
            fontSize: 25 * t,
            fontWeight: FontWeight.w500,
          ),
        ),
        SizedBox(width: 26 * u),
        Flexible(
          child: Image.asset(
            '$_a/fx_yatay_isik_sag.png',
            width: 160 * u,
            height: 12 * u,
            fit: BoxFit.fill,
          ),
        ),
      ],
    );
  }

  // ── Genel ilerleme paneli ──
  Widget _progressPanel(double u) {
    final t = u * 1.2;
    final progress = (_km / allSectors.last.targetKm).clamp(0.0, 1.0);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 52 * u),
      child: _NineSlice(
        asset: '$_a/panel_ilerleme_paneli.png',
        imageSize: const Size(828, 82),
        centerSlice: const Rect.fromLTRB(40, 30, 788, 52),
        s: u,
        padding: EdgeInsets.fromLTRB(40 * u, 13 * u, 30 * u, 17 * u),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${_done.length} / ${allSectors.length} Sektör Tamamlandı',
                    style: TextStyle(
                      color: const Color(0xFF9FEFFF),
                      fontSize: 21 * t,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: 9 * u),
                  LayoutBuilder(
                    builder: (context, c) {
                      final w = c.maxWidth;
                      return SizedBox(
                        height: 16 * u,
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: Image.asset(
                                '$_a/progress_track.png',
                                fit: BoxFit.fill,
                              ),
                            ),
                            if (progress > 0)
                              Positioned(
                                left: 0,
                                top: 0,
                                bottom: 0,
                                width: math.max(w * progress, 16 * u),
                                child: Image.asset(
                                  '$_a/progress_fill.png',
                                  fit: BoxFit.fill,
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            SizedBox(width: 26 * u),
            Text(
              '%${(progress * 100).toStringAsFixed(1)}',
              style: TextStyle(
                color: const Color(0xFF3FE0FF),
                fontSize: 29 * t,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────
  // Harita
  // ─────────────────────────────────────────────

  // Gezegen merkezleri ve çapları (928 genişlikli harita ızgarası, y: 300..1200).
  static const List<Offset> _centers = [
    Offset(174, 370),
    Offset(355, 488),
    Offset(557, 616),
    Offset(237, 735),
    Offset(298, 915),
    Offset(535, 1068),
  ];
  static const List<double> _diam = [119, 121, 123, 129, 137, 153];

  // Bağlantı eğrileri için kontrol noktası kaydırmaları (c1: başlangıçtan, c2: bitişten).
  static const List<List<Offset>> _ctrl = [
    [Offset(30, 75), Offset(-85, 5)],
    [Offset(35, 70), Offset(-80, -5)],
    [Offset(-70, 55), Offset(130, -25)],
    [Offset(-150, 50), Offset(-185, 5)],
    [Offset(55, 70), Offset(-95, -25)],
  ];

  static const double _mapTop = 300;
  static const double _mapH = 900;
  static const double _mapW = 928;

  Widget _map() {
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        final h = box.maxHeight;
        final s = math.min(math.min(w / _mapW, h / _mapH), 0.95);
        final sy = math.min(h / _mapH, s * 1.6);
        final offX = (w - _mapW * s) / 2;
        final offY = (h - _mapH * sy) / 2;
        Offset map(Offset p) =>
            Offset(offX + p.dx * s, offY + (p.dy - _mapTop) * sy);

        final pts = _centers.map(map).toList();
        final ctrl = <List<Offset>>[
          for (var i = 0; i < _ctrl.length; i++)
            [
              pts[i] + Offset(_ctrl[i][0].dx * s, _ctrl[i][0].dy * sy),
              pts[i + 1] + Offset(_ctrl[i][1].dx * s, _ctrl[i][1].dy * sy),
            ],
        ];
        final styles = [
          for (var i = 0; i < allSectors.length - 1; i++)
            switch (_stateOf(i + 1)) {
              _NodeState.done => _LineStyle.done,
              _NodeState.active => _LineStyle.next,
              _NodeState.locked => _LineStyle.future,
            },
        ];

        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _RoutePainter(
                  points: pts,
                  ctrl: ctrl,
                  styles: styles,
                  s: s,
                ),
              ),
            ),
            for (var i = 0; i < allSectors.length; i++)
              ..._planetNode(i, pts[i], _diam[i] * s, s),
          ],
        );
      },
    );
  }

  List<Widget> _planetNode(int i, Offset c, double d, double s) {
    final state = _stateOf(i);
    final sector = allSectors[i];
    final selected = i == _selected;
    final box = d * 1.75;
    final ts = s * 1.2;

    final planet = AnimatedBuilder(
      animation: _pulse,
      builder: (context, _) {
        final v = Curves.easeInOut.transform(_pulse.value);
        return Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            // Parlama
            if (state != _NodeState.locked)
              Image.asset(
                state == _NodeState.active
                    ? '$_a/fx_parlama_altin.png'
                    : '$_a/fx_parlama_mavi.png',
                width: d * (state == _NodeState.active ? 1.9 : 1.55),
                height: d * (state == _NodeState.active ? 1.9 : 1.55),
                opacity: AlwaysStoppedAnimation(
                  state == _NodeState.active ? 0.75 + 0.25 * v : 0.55,
                ),
              ),
            // Hologram taban
            Positioned(
              top: box / 2 + d * 0.22,
              child: Image.asset(
                state == _NodeState.active
                    ? '$_a/fx_hologram_taban_altin.png'
                    : '$_a/fx_hologram_taban_mavi.png',
                width: d * 1.22,
                height: d * 0.49,
                fit: BoxFit.fill,
                opacity: AlwaysStoppedAnimation(
                  state == _NodeState.locked ? 0.35 : 0.95,
                ),
              ),
            ),
            // Gezegen
            _planetImage(i, d, dim: state == _NodeState.locked),
            // Halka
            if (state == _NodeState.active)
              Transform.scale(
                scale: 1 + 0.035 * v,
                child: Image.asset(
                  '$_a/fx_gezegen_halka_altin.png',
                  width: d * 1.3,
                  height: d * 1.3,
                ),
              )
            else if (selected)
              Image.asset(
                '$_a/fx_gezegen_halka_mavi.png',
                width: d * 1.3,
                height: d * 1.3,
                opacity: AlwaysStoppedAnimation(0.7 + 0.3 * v),
              ),
            // Durum simgesi
            if (state == _NodeState.done)
              Image.asset(
                '$_a/icon_tamamlandi.png',
                width: d * 0.5,
                height: d * 0.52,
              )
            else if (state == _NodeState.active)
              Image.asset(
                '$_a/icon_kilit_rozeti.png',
                width: d * 0.46,
                height: d * 0.46,
              )
            else
              Opacity(
                opacity: 0.85,
                child: Image.asset(
                  '$_a/icon_kilit_altin.png',
                  width: d * 0.34,
                  height: d * 0.34,
                ),
              ),
          ],
        );
      },
    );

    void select() => setState(() => _selected = i);

    return [
      Positioned(
        left: c.dx - box / 2,
        top: c.dy - box / 2,
        width: box,
        height: box,
        child: GestureDetector(
          onTap: select,
          behavior: HitTestBehavior.translucent,
          child: planet,
        ),
      ),
      Positioned(
        left: c.dx + d / 2 - 6 * s,
        top: c.dy,
        child: FractionalTranslation(
          translation: const Offset(0, -0.5),
          child: GestureDetector(
            onTap: select,
            behavior: HitTestBehavior.opaque,
            child: _sectorLabel(sector, state, selected, s, ts),
          ),
        ),
      ),
    ];
  }

  Widget _sectorLabel(
    SectorDefinition sector,
    _NodeState state,
    bool selected,
    double s,
    double ts,
  ) {
    final gold = state == _NodeState.active;
    final locked = state == _NodeState.locked;
    final label = _NineSlice(
      asset: gold
          ? '$_a/panel_sektor_etiketi_altin.png'
          : '$_a/panel_sektor_etiketi_mavi.png',
      imageSize: gold ? const Size(290, 92) : const Size(290, 77),
      centerSlice: gold
          ? const Rect.fromLTRB(36, 34, 220, 58)
          : const Rect.fromLTRB(36, 28, 220, 49),
      s: s,
      constraints: BoxConstraints(minHeight: 100 * s),
      padding: EdgeInsets.fromLTRB(30 * s, 12 * s, 64 * s, 12 * s),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'SEKTÖR ${sector.index + 1}',
                style: TextStyle(
                  color: gold
                      ? const Color(0xFFFFC93C)
                      : locked
                      ? const Color(0xFF7FA8C0)
                      : const Color(0xFF3FE0FF),
                  fontSize: math.max(16 * ts, 8.5),
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.6 * s,
                ),
              ),
              if (gold) ...[
                SizedBox(width: 10 * s),
                Image.asset(
                  '$_a/icon_roket.png',
                  width: 32 * s,
                  height: 32 * s,
                ),
              ],
            ],
          ),
          SizedBox(height: 3 * s),
          Text(
            sector.name,
            style: TextStyle(
              color: locked
                  ? Colors.white.withValues(alpha: 0.62)
                  : Colors.white,
              fontSize: math.max((gold ? 27 : 23) * ts, 11),
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );

    if (!sector.givesRareSkinCard || gold) return label;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        label,
        Positioned(
          right: 18 * s,
          top: -18 * s,
          child: _rareTag(s, ts),
        ),
      ],
    );
  }

  Widget _rareTag(double s, double ts) {
    return SizedBox(
      width: 95 * s * 1.05,
      height: 33 * s * 1.05,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: Image.asset('$_a/tag_rare_blank.png', fit: BoxFit.fill),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              'NADİR',
              style: TextStyle(
                color: Colors.white,
                fontSize: 17 * ts,
                fontWeight: FontWeight.w900,
                fontStyle: FontStyle.italic,
                letterSpacing: 0.6 * s,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _planetImage(int i, double d, {bool dim = false}) {
    final img = Image.asset('$_a/planet_${i + 1}.png', width: d, height: d);
    if (!dim) return img;
    // Kilitli gezegen: soluk ve koyu.
    return ColorFiltered(
      colorFilter: const ColorFilter.matrix([
        0.30, 0.35, 0.10, 0, 0, //
        0.25, 0.40, 0.10, 0, 0, //
        0.25, 0.35, 0.20, 0, 0, //
        0, 0, 0, 1, 0,
      ]),
      child: img,
    );
  }

  // ─────────────────────────────────────────────
  // Alt bilgi paneli
  // ─────────────────────────────────────────────
  Widget _infoPanel(double u) {
    final t = u * 1.2;
    final i = _selected;
    final sector = allSectors[i];
    final state = _stateOf(i);

    final Color headColor = switch (state) {
      _NodeState.active => const Color(0xFFFFC93C),
      _NodeState.done => const Color(0xFF3FE0FF),
      _NodeState.locked => const Color(0xFF8FB4CC),
    };

    final String status = switch (state) {
      _NodeState.active =>
        '${_fmt(math.max(0, sector.targetKm - _km))} km kaldı',
      _NodeState.done => 'Sektör tamamlandı',
      _NodeState.locked => '${_fmt(sector.targetKm)} km gerekli',
    };

    final rewards = sector.rewardDescription
        .split('+')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    return _NineSlice(
      asset: '$_a/panel_alt_bilgi_paneli.png',
      imageSize: const Size(900, 365),
      centerSlice: const Rect.fromLTRB(80, 80, 820, 285),
      s: u,
      padding: EdgeInsets.fromLTRB(36 * u, 40 * u, 32 * u, 22 * u),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        child: Column(
          key: ValueKey(i),
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Gezegen önizleme
                SizedBox(
                  width: 172 * u,
                  height: 170 * u,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned.fill(
                        child: Image.asset(
                          '$_a/panel_gezegen_onizleme_cercevesi.png',
                          fit: BoxFit.fill,
                        ),
                      ),
                      _planetImage(i, 146 * u, dim: state == _NodeState.locked),
                    ],
                  ),
                ),
                SizedBox(width: 24 * u),
                // Başlık + açıklama
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Text(
                            'SEKTÖR ${i + 1}',
                            style: TextStyle(
                              color: headColor,
                              fontSize: 21 * t,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.2 * u,
                            ),
                          ),
                          SizedBox(width: 10 * u),
                          Image.asset(
                            switch (state) {
                              _NodeState.active => '$_a/icon_roket.png',
                              _NodeState.done => '$_a/icon_tamamlandi.png',
                              _NodeState.locked => '$_a/icon_kilit_altin.png',
                            },
                            width: 32 * u,
                            height: 32 * u,
                          ),
                        ],
                      ),
                      SizedBox(height: 4 * u),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          sector.name,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 33 * t,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      SizedBox(height: 5 * u),
                      Text(
                        sector.lore,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: const Color(0xFFB8C7DA),
                          fontSize: 17.5 * t,
                          height: 1.3,
                        ),
                      ),
                      SizedBox(height: 6 * u),
                      Text(
                        status,
                        style: TextStyle(
                          color: headColor,
                          fontSize: 17 * t,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                // Dikey ayraç
                Container(
                  width: 2 * u,
                  height: 175 * u,
                  margin: EdgeInsets.symmetric(horizontal: 18 * u),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        const Color(0xFF3FE0FF).withValues(alpha: 0),
                        const Color(0xFF3FE0FF).withValues(alpha: 0.55),
                        const Color(0xFF3FE0FF).withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
                // Ödüller
                SizedBox(
                  width: 236 * u,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'ÖDÜL',
                        style: TextStyle(
                          color: const Color(0xFF3FE0FF),
                          fontSize: 21 * t,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.2 * u,
                        ),
                      ),
                      SizedBox(height: 8 * u),
                      for (final r in rewards) _rewardRow(r, u, t),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 16 * u),
            Container(
              height: 1.5 * u,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    const Color(0xFF3FE0FF).withValues(alpha: 0),
                    const Color(0xFF3FE0FF).withValues(alpha: 0.45),
                    const Color(0xFF3FE0FF).withValues(alpha: 0),
                  ],
                ),
              ),
            ),
            SizedBox(height: 16 * u),
            _actionButton(sector, state, u, t),
          ],
        ),
      ),
    );
  }

  Widget _rewardRow(String text, double u, double t) {
    final lower = text.toLowerCase();
    final icon = lower.contains('coin')
        ? '$_a/icon_jeton.png'
        : lower.contains('skin')
        ? '$_a/icon_kacis_skin.png'
        : '$_a/icon_efsane_kart.png';
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 6 * u),
      child: Row(
        children: [
          SizedBox(
            width: 56 * u,
            height: 42 * u,
            child: Image.asset(icon, fit: BoxFit.contain),
          ),
          SizedBox(width: 14 * u),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                text.replaceAll('"', '“').replaceFirst('“ ', '” '),
                style: TextStyle(
                  color: const Color(0xFFFFC93C),
                  fontSize: 19.5 * t,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionButton(
    SectorDefinition sector,
    _NodeState state,
    double u,
    double t,
  ) {
    final (String label, String icon, Color textColor, List<double>? matrix) =
        switch (state) {
          _NodeState.active => (
            'SEKTÖRÜ AÇ',
            '$_a/icon_kilit_rozeti.png',
            const Color(0xFF3A2200),
            null,
          ),
          // Altın butonun kırmızı ve mavi kanalları yer değiştirince
          // camgöbeği bir "tamamlandı" butonu oluşuyor.
          _NodeState.done => (
            'POD GÜNLÜĞÜ',
            '$_a/icon_tamamlandi.png',
            const Color(0xFF00243A),
            const [
              0, 0, 1, 0, 0, //
              0, 1, 0, 0, 0, //
              1, 0, 0, 0, 0, //
              0, 0, 0, 1, 0,
            ],
          ),
          _NodeState.locked => (
            'KİLİTLİ',
            '$_a/icon_kilit_rozeti.png',
            const Color(0xFF1C2430),
            const [
              0.25, 0.45, 0.10, 0, -30, //
              0.25, 0.45, 0.10, 0, -25, //
              0.25, 0.45, 0.10, 0, -15, //
              0, 0, 0, 1, 0,
            ],
          ),
        };

    Widget bg = Image.asset(
      '$_a/button_unlock_blank.png',
      width: 448 * u,
      height: 88 * u,
      fit: BoxFit.fill,
    );
    if (matrix != null) {
      bg = ColorFiltered(colorFilter: ColorFilter.matrix(matrix), child: bg);
    }

    return GestureDetector(
      onTap: () => _onAction(sector, state),
      child: SizedBox(
        width: 448 * u,
        height: 88 * u,
        child: Stack(
          alignment: Alignment.center,
          children: [
            bg,
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset(icon, width: 46 * u, height: 46 * u),
                SizedBox(width: 12 * u),
                Text(
                  label,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 29 * t,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.6 * u,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _onAction(SectorDefinition sector, _NodeState state) {
    switch (state) {
      case _NodeState.active:
        // Sektör kat edilen mesafeyle açılır: oyuncuyu uçuşa (menüye) gönder.
        final remaining = math.max(0, sector.targetKm - _km);
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(
            content: Text(
              '${sector.name} için ${_fmt(remaining.toDouble())} km daha uç!',
            ),
            duration: const Duration(seconds: 2),
          ),
        );
        Navigator.of(context).popUntil(
          (r) => r.settings.name == '/menu' || r.isFirst,
        );
      case _NodeState.done:
        _showLog(sector);
      case _NodeState.locked:
        final prev = allSectors[math.max(0, sector.index - 1)];
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(
            content: Text('Önce ${prev.name} sektörünü tamamla.'),
            duration: const Duration(seconds: 2),
          ),
        );
    }
  }

  void _showLog(SectorDefinition sector) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          decoration: BoxDecoration(
            color: const Color(0xF0061A2E),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: const Color(0xFF3FE0FF).withValues(alpha: 0.5),
              width: 1.4,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF3FE0FF).withValues(alpha: 0.18),
                blurRadius: 24,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'POD GÜNLÜĞÜ — ${sector.name.toUpperCase()}',
                      style: const TextStyle(
                        color: Color(0xFF3FE0FF),
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.6,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.of(ctx).pop(),
                    child: Icon(
                      Icons.close,
                      color: Colors.white.withValues(alpha: 0.6),
                      size: 20,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                sector.constellationName,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.55),
                  fontSize: 12,
                  fontStyle: FontStyle.italic,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '"${sector.storyFragment}"',
                style: const TextStyle(
                  color: Color(0xFFCFF6FF),
                  fontSize: 13.5,
                  height: 1.55,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _fmt(double v) {
    final s = v.round().toString();
    final b = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
      b.write(s[i]);
    }
    return b.toString();
  }
}

// ─────────────────────────────────────────────
// Rota çizgileri
// ─────────────────────────────────────────────
enum _LineStyle { done, next, future }

class _RoutePainter extends CustomPainter {
  final List<Offset> points;
  final List<List<Offset>> ctrl;
  final List<_LineStyle> styles;
  final double s;

  const _RoutePainter({
    required this.points,
    required this.ctrl,
    required this.styles,
    required this.s,
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < styles.length; i++) {
      final a = points[i];
      final b = points[i + 1];
      final path = Path()
        ..moveTo(a.dx, a.dy)
        ..cubicTo(
          ctrl[i][0].dx,
          ctrl[i][0].dy,
          ctrl[i][1].dx,
          ctrl[i][1].dy,
          b.dx,
          b.dy,
        );
      switch (styles[i]) {
        case _LineStyle.done:
          _stroke(canvas, path, const Color(0xFF2FD8FF), 14 * s, 0.35,
              blur: 7 * s);
          _stroke(canvas, path, const Color(0xFF2FD8FF), 5 * s, 1);
          _stroke(canvas, path, const Color(0xFFCFF8FF), 1.8 * s, 0.9);
        case _LineStyle.next:
          final dashed = _dash(path, 16 * s, 11 * s);
          _stroke(canvas, dashed, const Color(0xFFFFC93C), 11 * s, 0.35,
              blur: 5 * s);
          _stroke(canvas, dashed, const Color(0xFFFFCF4A), 4.5 * s, 1);
        case _LineStyle.future:
          final dashed = _dash(path, 12 * s, 12 * s);
          _stroke(canvas, dashed, const Color(0xFF7FB8E0), 3.5 * s, 0.35);
      }
    }
  }

  void _stroke(
    Canvas canvas,
    Path path,
    Color color,
    double width,
    double alpha, {
    double blur = 0,
  }) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = width
      ..color = color.withValues(alpha: alpha);
    if (blur > 0) p.maskFilter = MaskFilter.blur(BlurStyle.normal, blur);
    canvas.drawPath(path, p);
  }

  Path _dash(Path source, double on, double off) {
    final out = Path();
    for (final ui.PathMetric m in source.computeMetrics()) {
      var d = 0.0;
      while (d < m.length) {
        out.addPath(m.extractPath(d, math.min(d + on, m.length)), Offset.zero);
        d += on + off;
      }
    }
    return out;
  }

  @override
  bool shouldRepaint(_RoutePainter old) =>
      old.points != points || old.styles != styles || old.s != s;
}

// ─────────────────────────────────────────────
// Ölçekli 9-dilim panel (asset köşeleri u ile ölçeklenir)
// ─────────────────────────────────────────────
class _NineSlice extends StatelessWidget {
  final String asset;
  final Size imageSize;
  final Rect centerSlice;
  final double s;
  final EdgeInsetsGeometry? padding;
  final BoxConstraints? constraints;
  final Widget child;

  const _NineSlice({
    required this.asset,
    required this.imageSize,
    required this.centerSlice,
    required this.s,
    required this.child,
    this.padding,
    this.constraints,
  });

  @override
  Widget build(BuildContext context) {
    final minW = imageSize.width - centerSlice.width;
    final minH = imageSize.height - centerSlice.height;
    return Container(
      constraints: constraints,
      child: Stack(
        alignment: AlignmentDirectional.centerStart,
        children: [
          Positioned.fill(
            child: LayoutBuilder(
              builder: (context, box) {
                final w = box.maxWidth / s;
                final h = box.maxHeight / s;
                if (w < minW || h < minH) {
                  return Image.asset(asset, fit: BoxFit.fill);
                }
                return OverflowBox(
                  alignment: Alignment.topLeft,
                  minWidth: 0,
                  minHeight: 0,
                  maxWidth: w,
                  maxHeight: h,
                  child: Transform.scale(
                    scale: s,
                    alignment: Alignment.topLeft,
                    child: Image.asset(
                      asset,
                      width: w,
                      height: h,
                      fit: BoxFit.fill,
                      centerSlice: centerSlice,
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(padding: padding ?? EdgeInsets.zero, child: child),
        ],
      ),
    );
  }
}
