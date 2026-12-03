import 'dart:async';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class RewardedAdService {
  RewardedAdService._privateConstructor();
  static final RewardedAdService instance =
      RewardedAdService._privateConstructor();

  RewardedAd? _ad;
  bool _isLoading = false;

  Future<void> initialize() async {
    await MobileAds.instance.initialize();
    _loadAd();
  }

  String get _adUnitId {
    // İzle ve Kazan – rewarded ad unit
    return 'ca-app-pub-4054059427083867/4094403343';
  }

  void _loadAd() {
    if (_isLoading || _ad != null) return;
    _isLoading = true;
    _loadCompleter = Completer<bool>();
    RewardedAd.load(
      adUnitId: _adUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _ad = ad;
          _isLoading = false;
          if (_loadCompleter != null && !_loadCompleter!.isCompleted) {
            _loadCompleter!.complete(true);
          }
        },
        onAdFailedToLoad: (error) {
          _ad = null;
          _isLoading = false;
          if (_loadCompleter != null && !_loadCompleter!.isCompleted) {
            _loadCompleter!.complete(false);
          }
        },
      ),
    );
  }

  Future<bool> ensureAdLoaded({
    Duration timeout = const Duration(seconds: 6),
  }) async {
    if (_ad != null) return true;
    if (!_isLoading) _loadAd();
    try {
      final c = _loadCompleter;
      if (c == null) return false;
      return await c.future.timeout(timeout);
    } catch (_) {
      return false;
    }
  }

  Completer<bool>? _loadCompleter;

  Future<bool> showRewardedAd() async {
    // Ensure ad is loaded (wait briefly)
    if (_ad == null) {
      _loadAd();
      final ok = await ensureAdLoaded(timeout: const Duration(seconds: 6));
      if (!ok) return false;
    }

    final completer = Completer<bool>();
    _ad!.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _ad = null;
        _loadAd();
        if (!completer.isCompleted) completer.complete(false);
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        _ad = null;
        _loadAd();
        if (!completer.isCompleted) completer.complete(false);
      },
    );

    _ad!.show(
      onUserEarnedReward: (ad, reward) {
        if (!completer.isCompleted) completer.complete(true);
      },
    );

    return completer.future;

    // Wait for an ad to load up to [timeout]. Returns true if ad was loaded.
  }
}
