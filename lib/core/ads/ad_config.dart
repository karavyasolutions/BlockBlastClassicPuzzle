/// AdMob configuration.
///
/// These are Google's official **test** IDs: they always serve test ads and
/// are safe to click. Before publishing, replace them with the app's own
/// AdMob IDs, here and in `android/app/src/main/AndroidManifest.xml`
/// (`com.google.android.gms.ads.APPLICATION_ID`).
abstract final class AdConfig {
  /// Test AdMob app ID (Android). Must match AndroidManifest.xml.
  static const String appId = 'ca-app-pub-3940256099942544~3347511713';

  /// Test adaptive banner unit.
  static const String bannerUnitId = 'ca-app-pub-3940256099942544/9214589741';

  /// Test interstitial (full-screen) unit.
  static const String interstitialUnitId =
      'ca-app-pub-3940256099942544/1033173712';

  /// Test rewarded unit.
  static const String rewardedUnitId = 'ca-app-pub-3940256099942544/5224354917';

  /// Delay after the board fills up before the full-screen ad, so the
  /// final move and Game Over card are seen first.
  static const Duration gameOverAdDelay = Duration(milliseconds: 1200);

  /// Wait before retrying a failed ad load.
  static const Duration retryDelay = Duration(seconds: 30);
}
