import 'package:pod_fighter/l10n/app_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:pod_fighter/services/monetization/ad_helper.dart';
import 'package:pod_fighter/widgets/common/shiny_blue_container.dart';

/// A small reusable widget that shows a "Watch ad to remove dangerous rocks" option.
///
/// Usage:
/// - Place this widget somewhere on the level/menu screen.
/// - Provide an `onActivated` callback that will be executed when the user earns the reward
///   (e.g. set a flag in the level to temporarily disable dangerous rocks).
class NoDangerRockAd extends StatefulWidget {
  final VoidCallback? onActivated;
  final AdManager? adManager;

  const NoDangerRockAd({super.key, this.onActivated, this.adManager});

  @override
  State<NoDangerRockAd> createState() => _NoDangerRockAdState();
}

class _NoDangerRockAdState extends State<NoDangerRockAd> {
  late final AdManager _adManager;
  bool _isLoading = false;
  bool _ownManager = false;

  @override
  void initState() {
    super.initState();
    if (widget.adManager != null) {
      _adManager = widget.adManager!;
      _ownManager = false;
    } else {
      _adManager = AdManager();
      _adManager.loadRewardedAd();
      _ownManager = true;
    }
  }

  @override
  void dispose() {
    if (_ownManager) {
      _adManager.dispose();
    }
    super.dispose();
  }

  void _watchAd() async {
    if (kIsWeb) {
      // On web fall back: immediately grant
      widget.onActivated?.call();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context)!.dangerous_rocks_removed_web,
          ),
        ),
      );
      return;
    }

    setState(() => _isLoading = true);
    _adManager.showRewardedAd(
      onUserEarnedReward: (ad, reward) {
        // user earned reward -> activate effect
        widget.onActivated?.call();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.dangerous_rocks_removed,
            ),
          ),
        );
      },
      onAdClosed: () {
        if (!mounted) return;
        setState(() => _isLoading = false);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // bad rock image
          Image.asset(
            'assets/images/level-assets/no-ad-rock.png',
            width: 150,
            fit: BoxFit.contain,
          ),
          const SizedBox(height: 8),
          Text(
            AppLocalizations.of(context)!.remove_dangerous_rocks,
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(
            AppLocalizations.of(context)!.watch_ad_remove_rocks,
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70, fontSize: 12),
          ),
          const SizedBox(height: 15),
          Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.topCenter,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: ShinyBlueContainer(
                  width: 210,
                  height: 48,
                  borderRadius: BorderRadius.circular(8),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: _isLoading ? null : _watchAd,
                      child: Center(
                        child: _isLoading
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                AppLocalizations.of(
                                  context,
                                )!.watch_remove_rocks_button,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: Colors.white,
                                ),
                              ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFF6B35), Color(0xFFFFD700)],
                    ),
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [
                      BoxShadow(
                        color: Color(0xFFFF6B35),
                        blurRadius: 6,
                        spreadRadius: 0,
                      ),
                    ],
                  ),
                  child: const Text(
                    'Reklam',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.5,
                      shadows: [
                        Shadow(
                          color: Colors.black45,
                          blurRadius: 3,
                          offset: Offset(0, 1),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
