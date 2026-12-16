import 'package:flutter/foundation.dart';

/// AdMob configuration.
///
/// The AdMob **app ID** is set in `android/admob.properties` (read by
/// `android/app/build.gradle.kts` into AndroidManifest.xml).
///
/// **Ad unit IDs:** release builds use this app's real units. Debug and
/// profile builds use Google's official test units, so ads seen while
/// developing are always safe to tap (tapping your own real ads can get the
/// AdMob account suspended).
abstract final class AdConfig {
  /// Real ads only in release builds.
  static const bool useRealAds = kReleaseMode;

  // Real units for Block Blast Classic Puzzle.
  static const _realBanner = 'ca-app-pub-7687233197856980/1227832357';
  static const _realInterstitial = 'ca-app-pub-7687233197856980/9632760972';
  static const _realRewarded = 'ca-app-pub-7687233197856980/7760296167';

  // Google's official test units.
  static const _testBanner = 'ca-app-pub-3940256099942544/9214589741';
  static const _testInterstitial = 'ca-app-pub-3940256099942544/1033173712';
  static const _testRewarded = 'ca-app-pub-3940256099942544/5224354917';

  /// Adaptive banner unit.
  static const String bannerUnitId = useRealAds ? _realBanner : _testBanner;

  /// Interstitial (full-screen) unit.
  static const String interstitialUnitId = useRealAds
      ? _realInterstitial
      : _testInterstitial;

  /// Rewarded unit (+10 coins).
  static const String rewardedUnitId = useRealAds
      ? _realRewarded
      : _testRewarded;

  /// Delay after the board fills up before the full-screen ad, so the
  /// final move and Game Over card are seen first.
  static const Duration gameOverAdDelay = Duration(milliseconds: 1200);

  /// Wait before retrying a failed ad load.
  static const Duration retryDelay = Duration(seconds: 30);
}
