import 'package:flutter/foundation.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:url_launcher/url_launcher.dart';

/// Utility service to direct users to the Play Store review flow.
///
/// Usage:
/// - `FeedbackService.requestReviewOrOpenStore()` tries the native in-app review
///   (Play Core) and falls back to opening the Play Store listing.
/// - `FeedbackService.openStoreListing()` always opens the store listing.
class FeedbackService {
  static final InAppReview _inAppReview = InAppReview.instance;
  // Your Android package id
  static const String _androidPackageName = 'com.nodgames.controlsurvive';
  static final Uri _playStoreUri = Uri.parse(
    'https://play.google.com/store/apps/details?id=$_androidPackageName',
  );

  /// Try to show the native in-app review dialog; if not available, open the store listing.
  static Future<void> requestReviewOrOpenStore() async {
    try {
      // On web InAppReview is not available; use web link instead.
      if (kIsWeb) {
        await _openWebStoreListing();
        return;
      }

      if (await _inAppReview.isAvailable()) {
        await _inAppReview.requestReview();
      } else {
        // Try platform store listing (may open Play Store on Android)
        await _inAppReview.openStoreListing();
      }
    } catch (e) {
      // On error, try to open the store listing as a fallback.
      try {
        if (kIsWeb) {
          await _openWebStoreListing();
        } else {
          await _inAppReview.openStoreListing();
        }
      } catch (err) {
        // Last resort: open the Play Store web URL
        try {
          await _openWebStoreListing();
        } catch (_) {}
      }
    }
  }

  /// Open the Play Store / App Store listing so the user can leave a review/comment.
  static Future<void> openStoreListing() async {
    try {
      if (kIsWeb) {
        await _openWebStoreListing();
      } else {
        await _inAppReview.openStoreListing();
      }
      // ignore: empty_catches
    } catch (e) {}
  }

  static Future<void> _openWebStoreListing() async {
    try {
      if (!await launchUrl(
        _playStoreUri,
        mode: LaunchMode.externalApplication,
      )) {
        throw 'Could not launch $_playStoreUri';
      }
      // ignore: empty_catches
    } catch (e) {}
  }
}
