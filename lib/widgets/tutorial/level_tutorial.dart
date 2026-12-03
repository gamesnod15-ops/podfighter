import 'package:pod_fighter/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:pod_fighter/widgets/common/shiny_blue_container.dart';

class LevelTutorial extends StatefulWidget {
  final int level;
  final VoidCallback onGotIt;

  const LevelTutorial({super.key, required this.level, required this.onGotIt});

  @override
  State<LevelTutorial> createState() => _LevelTutorialState();
}

class _LevelTutorialState extends State<LevelTutorial> {
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    return _page == 0 ? _buildPage1(context) : _buildPage2(context);
  }

  // Sayfa 1 — Kaya & Elmas
  Widget _buildPage1(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Column(
              children: [
                Image.asset(
                  'assets/images/level-assets/gray-rock.png',
                  width: 100,
                  height: 100,
                ),
                const SizedBox(height: 4),
                Text(
                  AppLocalizations.of(context)!.dangerous_rock,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 16),
            Column(
              children: [
                Image.asset(
                  'assets/images/level-assets/blue-diamond.png',
                  width: 85,
                  height: 85,
                ),
                const SizedBox(height: 20),
                Text(
                  AppLocalizations.of(context)!.collectible,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8.0),
          child: Text(
            AppLocalizations.of(context)!.level_tutorial_description,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70),
          ),
        ),
        const SizedBox(height: 16),
        // Sayfa göstergesi
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _dot(active: true),
            const SizedBox(width: 6),
            _dot(active: false),
          ],
        ),
        const SizedBox(height: 12),
        ShinyBlueContainer(
          width: 180,
          height: 48,
          borderRadius: BorderRadius.circular(8),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => setState(() => _page = 1),
              child: const Center(
                child: Text(
                  'İleri  ›',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // Sayfa 2 — Yakıt
  Widget _buildPage2(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            color: Colors.cyan.withValues(alpha: 0.12),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.cyanAccent, width: 2.5),
            boxShadow: [
              BoxShadow(
                color: Colors.cyanAccent.withValues(alpha: 0.45),
                blurRadius: 20,
                spreadRadius: 4,
              ),
            ],
          ),
          child: const Icon(
            Icons.local_gas_station,
            color: Colors.cyanAccent,
            size: 44,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          '⛽  Yakıt',
          style: const TextStyle(
            color: Colors.cyanAccent,
            fontSize: 22,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4.0),
          child: Text(
            AppLocalizations.of(context)!.fuel_tutorial_description,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 14,
              height: 1.5,
            ),
          ),
        ),
        const SizedBox(height: 16),
        // Yakıt barı görseli
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.local_gas_station,
              color: Colors.blue.shade300,
              size: 24,
            ),
            const SizedBox(width: 8),
            Container(
              width: 120,
              height: 18,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: Colors.blue.shade200, width: 1.5),
              ),
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: 0.62,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.blue.shade400,
                        Colors.cyanAccent.shade100,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            const Text(
              '← Sol üst',
              style: TextStyle(color: Colors.white54, fontSize: 12),
            ),
          ],
        ),
        const SizedBox(height: 16),
        // Sayfa göstergesi
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _dot(active: false),
            const SizedBox(width: 6),
            _dot(active: true),
          ],
        ),
        const SizedBox(height: 12),
        ShinyBlueContainer(
          width: 180,
          height: 48,
          borderRadius: BorderRadius.circular(8),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: widget.onGotIt,
              child: Center(
                child: Text(
                  AppLocalizations.of(context)!.got_it,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _dot({required bool active}) {
    return Container(
      width: active ? 10 : 7,
      height: active ? 10 : 7,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: active ? Colors.cyanAccent : Colors.white.withValues(alpha: 0.3),
      ),
    );
  }
}
