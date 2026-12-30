import 'package:flutter/foundation.dart';

/// AdMob configuration.
///
/// The AdMob **app ID** is set in `android/admob.properties` (read by
/// `android/app/build.gradle.kts` into AndroidManifest.xml).
///
/// **Ad unit IDs:** release builds use this app's real units. Debug and
/// profile builds, and release builds made with `--dart-define=TEST_ADS=true`
/// (tester APKs), use Google's official test units, which are always safe to
/// tap (tapping your own real ads can get the AdMob account suspended).
abstract final class AdConfig {
  /// Forces Google's test ads in a release build, for testers:
  /// `flutter build apk --release --dart-define=TEST_ADS=true`
  static const bool forceTestAds = bool.fromEnvironment('TEST_ADS');

  /// Real ads only in release builds (unless [forceTestAds]).
  static const bool useRealAds = kReleaseMode && !forceTestAds;

  // Real units for Plocksy Blocks.
  static const _realBanner = 'ca-app-pub-7687233197856980/1024776083';
  static const _realInterstitial = 'ca-app-pub-7687233197856980/8244790557';
  static const _realRewarded = 'ca-app-pub-7687233197856980/6632325983';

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

  /// A full-screen ad is shown on every this-many-th Game Over.
  static const int gameOversPerAd = 5;

  /// Delay after the board fills up before the full-screen ad, so the
  /// final move and Game Over card are seen first.
  static const Duration gameOverAdDelay = Duration(milliseconds: 1200);

  /// Wait before retrying a failed ad load.
  static const Duration retryDelay = Duration(seconds: 30);
}
