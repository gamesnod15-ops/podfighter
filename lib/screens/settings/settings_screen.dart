import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../services/audio_service.dart';
import '../../services/game_settings.dart';
import '../../services/platform/feedback_service.dart';
import '../../services/platform/haptic_service.dart';

const _cyan = Color(0xFF2FD3FF);
const _rim = Color(0xFF25507F);
const _privacyUrl = 'https://sites.google.com/view/policy-privacy-cs/ana-sayfa';

/// Settings page (Ayarlar). Every control writes straight to [GameSettings],
/// which the audio service and the game read live.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final GameSettings _s = GameSettings.instance;

  @override
  void initState() {
    super.initState();
    _s.addListener(_onChanged);
  }

  @override
  void dispose() {
    _s.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  void _toast(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF12305A),
        ),
      );
  }

  // ───────────────────────────── Actions ─────────────────────────────

  Future<void> _resetDefaults() async {
    final ok = await _confirm(
      'Varsayılan Ayarlar',
      'Tüm ayarlar ilk hallerine dönecek. Oyun ilerlemen etkilenmez.',
      'Sıfırla',
    );
    if (ok != true) return;
    await _s.resetToDefaults();
    _toast('Ayarlar varsayılana döndü');
  }

  Future<bool?> _confirm(String title, String body, String action) {
    return showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: const Color(0xFF0E2242),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: _rim, width: 1.5),
        ),
        title: Text(title, style: const TextStyle(color: Colors.white)),
        content: Text(
          body,
          style: TextStyle(color: Colors.white.withValues(alpha: 0.8)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF1E8FE0),
            ),
            child: Text(action),
          ),
        ],
      ),
    );
  }

  Future<void> _openCloudSave() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (c) => _sheet(
        title: 'Bulut Kaydı',
        subtitle:
            'İlerlemeni (paralar, podlar, seviyeler, ayarlar) tek bir yedek '
            'koduna dönüştür. Kodu Drive, e-posta veya not uygulamana kaydet; '
            'yeni bir telefonda geri yükleyerek kaldığın yerden devam et.',
        children: [
          _sheetButton(
            icon: Icons.cloud_upload_rounded,
            label: 'Yedek Oluştur ve Paylaş',
            onTap: () async {
              Navigator.pop(c);
              final code = await GameSettings.exportSaveCode();
              await Clipboard.setData(ClipboardData(text: code));
              _toast('Yedek kodu panoya kopyalandı');
              await SharePlus.instance.share(
                ShareParams(text: code, subject: 'Pod Fighter yedek kodu'),
              );
            },
          ),
          const SizedBox(height: 12),
          _sheetButton(
            icon: Icons.cloud_download_rounded,
            label: 'Yedeği Geri Yükle',
            onTap: () {
              Navigator.pop(c);
              _restoreSave();
            },
          ),
        ],
      ),
    );
  }

  Future<void> _restoreSave() async {
    final controller = TextEditingController();
    final clip = await Clipboard.getData(Clipboard.kTextPlain);
    if (clip?.text?.startsWith('PODSAVE1:') ?? false) {
      controller.text = clip!.text!;
    }
    if (!mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: const Color(0xFF0E2242),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: _rim, width: 1.5),
        ),
        title: const Text(
          'Yedeği Geri Yükle',
          style: TextStyle(color: Colors.white),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Yedek kodunu yapıştır. Bu cihazdaki mevcut ilerleme yedektekiyle '
              'değiştirilecek.',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.8)),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              maxLines: 3,
              style: const TextStyle(color: Colors.white, fontSize: 12),
              decoration: InputDecoration(
                hintText: 'PODSAVE1:...',
                hintStyle: TextStyle(
                  color: Colors.white.withValues(alpha: 0.3),
                ),
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.06),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF1E8FE0),
            ),
            child: const Text('Geri Yükle'),
          ),
        ],
      ),
    );
    final code = controller.text;
    controller.dispose();
    if (ok != true) return;
    final restored = await GameSettings.importSaveCode(code);
    _toast(restored ? 'Yedek geri yüklendi' : 'Geçersiz yedek kodu');
  }

  Future<void> _openSupport() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (c) => _sheet(
        title: 'Destek ve Geri Bildirim',
        subtitle:
            'Görüşlerin oyunu geliştirmemize yardım ediyor. Mağazada yorum '
            'bırakabilir ya da uygulama sayfasından bize ulaşabilirsin.',
        children: [
          _sheetButton(
            icon: Icons.star_rounded,
            label: 'Oyunu Değerlendir',
            onTap: () {
              Navigator.pop(c);
              FeedbackService.requestReviewOrOpenStore();
            },
          ),
          const SizedBox(height: 12),
          _sheetButton(
            icon: Icons.storefront_rounded,
            label: 'Mağaza Sayfasını Aç',
            onTap: () {
              Navigator.pop(c);
              FeedbackService.openStoreListing();
            },
          ),
        ],
      ),
    );
  }

  Future<void> _openPrivacy() async {
    final ok = await launchUrl(
      Uri.parse(_privacyUrl),
      mode: LaunchMode.externalApplication,
    );
    if (!ok) _toast('Sayfa açılamadı');
  }

  // ───────────────────────────── Build ─────────────────────────────

  /// Row height and gap between blocks, sized so the list fills the screen
  /// between the header and the platform.
  double _rowH = 44;
  double _gap = 10;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final topPad = math.max(4.0, mq.padding.top - 14);
    const bottomPad = 96.0;
    final avail = mq.size.height - topPad - bottomPad;
    const fixed = 46.0 + 46 + 8 + 7; // header, reset, card padding, dividers
    _rowH = ((avail - fixed - 5 * 16) / 11).clamp(44.0, 54.0);
    _gap = ((avail - fixed - 11 * _rowH) / 5.4).clamp(10.0, 40.0);
    return Scaffold(
      backgroundColor: const Color(0xFF050B17),
      body: Stack(
        fit: StackFit.expand,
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
                    Colors.black.withValues(alpha: 0.1),
                    const Color(0xFF050B17).withValues(alpha: 0.6),
                    const Color(0xFF050B17).withValues(alpha: 0.3),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: -20,
            child: IgnorePointer(
              child: Image.asset(
                'assets/images/hangar/platform.png',
                height: 110,
                fit: BoxFit.contain,
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(14, topPad, 14, bottomPad),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _header(),
                  SizedBox(height: _gap * 1.4),
                  _card([
                    _sliderRow(
                      icon: Icons.music_note_rounded,
                      label: 'Müzik',
                      value: _s.musicVolume,
                      onChanged: _s.setMusicVolume,
                    ),
                    _sliderRow(
                      icon: Icons.graphic_eq_rounded,
                      label: 'Ses Efektleri',
                      value: _s.sfxVolume,
                      onChanged: _s.setSfxVolume,
                      onChangeEnd: (_) => AudioService().playButtonSound(),
                    ),
                    _switchRow(
                      icon: Icons.vibration_rounded,
                      label: 'Titreşim',
                      value: _s.vibration,
                      onChanged: (v) async {
                        await _s.setVibration(v);
                        if (v) HapticService.lightVibration();
                      },
                    ),
                  ]),
                  SizedBox(height: _gap),
                  _card([
                    _segmentRow(
                      icon: Icons.desktop_windows_rounded,
                      label: 'Grafik Kalitesi',
                      options: const ['Düşük', 'Orta', 'Yüksek'],
                      selected: _s.graphicsQuality,
                      onSelect: _s.setGraphicsQuality,
                    ),
                    _segmentRow(
                      icon: Icons.speed_rounded,
                      label: 'FPS Sınırı',
                      options: const ['30', '60', '120'],
                      selected: const [30, 60, 120].indexOf(_s.fpsLimit),
                      onSelect: (i) => _s.setFpsLimit(const [30, 60, 120][i]),
                    ),
                    _switchRow(
                      icon: Icons.auto_awesome_rounded,
                      label: 'Savaş Efektleri',
                      value: _s.battleEffects,
                      onChanged: _s.setBattleEffects,
                    ),
                    _switchRow(
                      icon: Icons.center_focus_strong_rounded,
                      label: 'Ekran Sarsıntısı',
                      value: _s.screenShake,
                      onChanged: _s.setScreenShake,
                    ),
                  ]),
                  SizedBox(height: _gap),
                  _card([
                    _sliderRow(
                      icon: Icons.my_location_rounded,
                      label: 'Hareket Hassasiyeti',
                      value: _s.sensitivity,
                      onChanged: _s.setSensitivity,
                    ),
                  ]),
                  SizedBox(height: _gap),
                  _card([
                    _linkRow(
                      icon: Icons.cloud_upload_outlined,
                      label: 'Bulut Kaydı',
                      onTap: _openCloudSave,
                    ),
                    _linkRow(
                      icon: Icons.headset_mic_outlined,
                      label: 'Destek ve Geri Bildirim',
                      onTap: _openSupport,
                    ),
                    _linkRow(
                      icon: Icons.shield_outlined,
                      label: 'Gizlilik Politikası',
                      onTap: _openPrivacy,
                    ),
                  ]),
                  SizedBox(height: _gap),
                  Center(child: _resetButton()),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _header() {
    return SizedBox(
      height: 46,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Title with a glowing line underneath
          Positioned(
            left: 70,
            right: 70,
            bottom: 1,
            child: Container(
              height: 2,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0x002FD3FF), _cyan, Color(0x002FD3FF)],
                ),
                boxShadow: [BoxShadow(color: Color(0x992FD3FF), blurRadius: 8)],
              ),
            ),
          ),
          const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.settings_rounded,
                color: Color(0xFF6FD8FF),
                size: 28,
                shadows: [Shadow(color: Color(0xAA2FD3FF), blurRadius: 12)],
              ),
              SizedBox(width: 10),
              Text(
                'Ayarlar',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          Positioned(
            left: 0,
            child: GestureDetector(
              onTap: () => Navigator.of(context).maybePop(),
              child: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: const Color(0xCC0E2240),
                  border: Border.all(
                    color: const Color(0xFF2E6CA8),
                    width: 1.6,
                  ),
                  boxShadow: const [
                    BoxShadow(color: Color(0x442FD3FF), blurRadius: 10),
                  ],
                ),
                child: const Icon(
                  Icons.chevron_left_rounded,
                  color: Color(0xFF6FD8FF),
                  size: 32,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _card(List<Widget> rows) {
    final children = <Widget>[];
    for (int i = 0; i < rows.length; i++) {
      if (i > 0) {
        children.add(
          Container(
            height: 1,
            margin: const EdgeInsets.symmetric(horizontal: 14),
            color: const Color(0x4D3B6FA6),
          ),
        );
      }
      children.add(rows[i]);
    }
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xD9122A4C), Color(0xD90A1931)],
        ),
        border: Border.all(color: _rim, width: 1.4),
        boxShadow: const [
          BoxShadow(color: Color(0x33000000), blurRadius: 12),
          BoxShadow(color: Color(0x1A2FD3FF), blurRadius: 16),
        ],
      ),
      child: Column(children: children),
    );
  }

  Widget _rowShell({
    required IconData icon,
    required String label,
    required Widget trailing,
    double labelFlex = 0,
    VoidCallback? onTap,
  }) {
    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
      child: SizedBox(
        height: _rowH,
        child: Row(
          children: [
            Icon(icon, color: const Color(0xFF6FD8FF), size: 21),
            const SizedBox(width: 10),
            if (labelFlex > 0)
              SizedBox(
                width: labelFlex,
                child: Text(label, style: _labelStyle, maxLines: 1),
              )
            else
              Text(label, style: _labelStyle),
            const SizedBox(width: 10),
            Expanded(child: trailing),
          ],
        ),
      ),
    );
    if (onTap == null) return row;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: row,
    );
  }

  static const _labelStyle = TextStyle(
    color: Colors.white,
    fontSize: 14,
    fontWeight: FontWeight.w600,
  );

  Widget _sliderRow({
    required IconData icon,
    required String label,
    required double value,
    required ValueChanged<double> onChanged,
    ValueChanged<double>? onChangeEnd,
  }) {
    return _rowShell(
      icon: icon,
      label: label,
      labelFlex: label.length > 14 ? 138 : 84,
      trailing: Row(
        children: [
          Expanded(
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 6,
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
                activeTrackColor: _cyan,
                inactiveTrackColor: const Color(0xFF1C3150),
                thumbColor: Colors.white,
                overlayColor: const Color(0x332FD3FF),
                thumbShape: const _GlowThumb(),
                trackShape: const RoundedRectSliderTrackShape(),
              ),
              child: Slider(
                value: value,
                onChanged: onChanged,
                onChangeEnd: onChangeEnd,
              ),
            ),
          ),
          SizedBox(
            width: 40,
            child: Text(
              '%${(value * 100).round()}',
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _switchRow({
    required IconData icon,
    required String label,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return _rowShell(
      icon: icon,
      label: label,
      onTap: () => onChanged(!value),
      trailing: Align(
        alignment: Alignment.centerRight,
        child: _GlowSwitch(value: value, onChanged: onChanged),
      ),
    );
  }

  Widget _segmentRow({
    required IconData icon,
    required String label,
    required List<String> options,
    required int selected,
    required ValueChanged<int> onSelect,
  }) {
    return _rowShell(
      icon: icon,
      label: label,
      labelFlex: 104,
      trailing: Container(
        height: 32,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: const Color(0xFF0A1830),
          border: Border.all(color: const Color(0xFF2B4466), width: 1.4),
        ),
        child: Row(
          children: [
            for (int i = 0; i < options.length; i++)
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onSelect(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    alignment: Alignment.center,
                    decoration: i == selected
                        ? BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            gradient: const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0xFF1C5C93), Color(0xFF0F3763)],
                            ),
                            border: Border.all(color: _cyan, width: 1.6),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x662FD3FF),
                                blurRadius: 10,
                              ),
                            ],
                          )
                        : null,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        options[i],
                        style: TextStyle(
                          color: i == selected
                              ? Colors.white
                              : Colors.white.withValues(alpha: 0.85),
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _linkRow({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    String? trailing,
  }) {
    return _rowShell(
      icon: icon,
      label: label,
      onTap: onTap,
      trailing: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          if (trailing != null)
            Text(
              trailing,
              style: const TextStyle(color: Colors.white, fontSize: 13),
            ),
          const SizedBox(width: 6),
          const Icon(
            Icons.chevron_right_rounded,
            color: Color(0xFF6FD8FF),
            size: 30,
          ),
        ],
      ),
    );
  }

  Widget _resetButton() {
    return GestureDetector(
      onTap: _resetDefaults,
      child: Container(
        height: 46,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xE6123A66), Color(0xE60A2445)],
          ),
          border: Border.all(color: _cyan, width: 1.6),
          boxShadow: const [
            BoxShadow(color: Color(0x662FD3FF), blurRadius: 16),
          ],
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.restart_alt_rounded, color: Colors.white, size: 22),
            SizedBox(width: 10),
            Text(
              'Varsayılan Ayarlara Dön',
              style: TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sheet({
    required String title,
    required String subtitle,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 28),
      decoration: const BoxDecoration(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF12305A), Color(0xFF081428)],
        ),
        border: Border(top: BorderSide(color: _rim, width: 1.5)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.75),
                height: 1.4,
              ),
            ),
            const SizedBox(height: 18),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _sheetButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 54,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: const Color(0xFF123A66),
          border: Border.all(color: _cyan, width: 1.4),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white),
            const SizedBox(width: 12),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pill switch in the design's cyan style.
class _GlowSwitch extends StatelessWidget {
  const _GlowSwitch({required this.value, required this.onChanged});
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 48,
        height: 26,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(13),
          color: value ? const Color(0xFF14C3EA) : const Color(0xFF223652),
          boxShadow: value
              ? const [BoxShadow(color: Color(0x882FD3FF), blurRadius: 10)]
              : const [],
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 20,
            height: 20,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              boxShadow: [BoxShadow(color: Color(0x55000000), blurRadius: 3)],
            ),
          ),
        ),
      ),
    );
  }
}

/// Slider thumb: white knob with a cyan ring and glow.
class _GlowThumb extends SliderComponentShape {
  const _GlowThumb();

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => const Size(20, 20);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final canvas = context.canvas;
    canvas.drawCircle(
      center,
      11,
      Paint()
        ..color = const Color(0x882FD3FF)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawCircle(center, 10, Paint()..color = _cyan);
    canvas.drawCircle(center, 7, Paint()..color = Colors.white);
  }
}
