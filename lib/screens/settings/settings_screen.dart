import 'package:pod_fighter/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/audio_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final AudioService _audioService = AudioService();
  bool soundEnabled = true;
  bool vibrationEnabled = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      soundEnabled = prefs.getBool('soundEnabled') ?? true;
      vibrationEnabled = prefs.getBool('vibrationEnabled') ?? true;
    });
  }

  Future<void> _saveSetting(String key, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.fromARGB(255, 17, 41, 113), // daha koyu
              Color.fromARGB(255, 23, 31, 66),
              Color.fromARGB(255, 13, 22, 48),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Üst bar: geri butonu + başlık
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      iconSize: 30,
                      color: Colors.white,
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.white.withValues(alpha: 0.1),
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.2),
                        ),
                      ),
                      icon: const Icon(Icons.arrow_back_rounded),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      AppLocalizations.of(context)!.settings,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              // Ayar kartları ortada
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: 400),
                    child: ListView(
                      shrinkWrap: true,
                      padding: EdgeInsets.all(20),
                      children: [
                        _buildSettingCard(
                          icon: Image.asset(
                            'assets/images/icons/voice-ic.png',
                            width: 34,
                            height: 34,
                          ),
                          title: AppLocalizations.of(context)!.sound_effects,
                          subtitle: AppLocalizations.of(
                            context,
                          )!.sound_effects_subtitle,
                          value: soundEnabled,
                          onChanged: (value) {
                            setState(() => soundEnabled = value);
                            _saveSetting('soundEnabled', value);
                            // AudioService'e bildir
                            _audioService.soundEnabled = value;
                            if (!value) {
                              _audioService
                                  .stopMusic(); // Ses kapalıysa müziği durdur
                            } else {
                              // Ses açıldığında menü müziğini çal
                              _audioService.playMusic('menu');
                            }
                          },
                        ),
                        SizedBox(height: 15),
                        _buildSettingCard(
                          icon: Image.asset(
                            'assets/images/icons/vibrance-ic.png',
                            width: 34,
                            height: 34,
                          ),
                          title: AppLocalizations.of(context)!.vibration,
                          subtitle: AppLocalizations.of(
                            context,
                          )!.vibration_subtitle,
                          value: vibrationEnabled,
                          onChanged: (value) {
                            setState(() => vibrationEnabled = value);
                            _saveSetting('vibrationEnabled', value);
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSettingCard({
    required Widget icon,
    required String title,
    required String subtitle,
    required bool value,
    required Function(bool) onChanged,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: ListTile(
        contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        leading: Container(child: icon),
        title: Text(
          title,
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.6),
            fontSize: 14,
          ),
        ),
        trailing: Switch(
          value: value,
          onChanged: onChanged,
          activeTrackColor: Colors.cyan,
        ),
      ),
    );
  }
}
