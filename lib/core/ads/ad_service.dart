import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Everything the app needs from an ad network. Game code only talks to
/// this interface, so the SDK can be swapped and tests use [FakeAdService].
abstract interface class AdService {
  /// Asks for consent where required, starts the SDK and preloads ads.
  /// Never throws: without ads the app keeps working.
  Future<void> init();

  /// Bottom banner for a screen (an empty box when no ad is available).
  Widget banner(BuildContext context);

  /// Shows a full-screen ad if one is ready. Completes when it closes (or
  /// immediately when none is ready). Preloads the next one.
  Future<void> showInterstitial();

  /// Whether a rewarded ad is loaded and can be shown now.
  ValueListenable<bool> get rewardedReady;

  /// Shows a rewarded ad. Completes with `true` only if the player watched
  /// it long enough to earn the reward.
  Future<bool> showRewarded();
}

/// Ad service for tests and fallbacks: records calls, shows no real ads.
class FakeAdService implements AdService {
  FakeAdService({
    bool rewardedAvailable = true,
    this.earnReward = true,
    this.bannerHeight = 0,
  }) : _rewardedReady = ValueNotifier(rewardedAvailable);

  /// Whether a shown rewarded ad grants its reward (false = closed early).
  bool earnReward;

  /// Height of the placeholder banner (0 hides it).
  final double bannerHeight;

  final ValueNotifier<bool> _rewardedReady;
  int interstitialsShown = 0;
  int rewardedShown = 0;

  set rewardedAvailable(bool v) => _rewardedReady.value = v;

  @override
  Future<void> init() async {}

  @override
  Widget banner(BuildContext context) => SizedBox(
    key: const ValueKey('ad-banner'),
    height: bannerHeight,
    width: double.infinity,
    child: bannerHeight > 0 ? const ColoredBox(color: Color(0x22000000)) : null,
  );

  @override
  Future<void> showInterstitial() async => interstitialsShown++;

  @override
  ValueListenable<bool> get rewardedReady => _rewardedReady;

  @override
  Future<bool> showRewarded() async {
    if (!_rewardedReady.value) return false;
    rewardedShown++;
    return earnReward;
  }
}
