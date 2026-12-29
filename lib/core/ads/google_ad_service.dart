import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:material_ui/material_ui.dart';

import 'ad_config.dart';
import 'ad_service.dart';

/// [AdService] backed by Google AdMob (`google_mobile_ads`).
///
/// Ads are family-safe (rated G). Consent is gathered with Google's User
/// Messaging Platform before any ad is requested, where the law requires it.
class GoogleAdService implements AdService {
  /// True once consent is settled and the SDK is running. Banners listen to
  /// it because Home is usually on screen before ads are ready.
  final _adsReady = ValueNotifier(false);
  InterstitialAd? _interstitial;
  RewardedAd? _rewarded;
  bool _loadingInterstitial = false;
  bool _loadingRewarded = false;
  bool _starting = false;
  Timer? _rewardedRetry;
  final _rewardedReady = ValueNotifier(false);

  @override
  ValueListenable<bool> get rewardedReady => _rewardedReady;

  @override
  Future<void> init() async {
    if (_starting || _adsReady.value) return;
    _starting = true;
    try {
      await _gatherConsent();
      if (!await ConsentInformation.instance.canRequestAds()) return;
      await MobileAds.instance.initialize();
      await MobileAds.instance.updateRequestConfiguration(
        RequestConfiguration(maxAdContentRating: MaxAdContentRating.g),
      );
      _adsReady.value = true;
      _loadInterstitial();
      _loadRewarded();
    } catch (e) {
      debugPrint('Ads unavailable: $e');
    } finally {
      _starting = false;
    }
  }

  /// Shows Google's consent form if this user needs one (e.g. EU/UK).
  Future<void> _gatherConsent() {
    final done = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () async {
        await ConsentForm.loadAndShowConsentFormIfRequired((error) {
          if (error != null) debugPrint('Consent form: ${error.message}');
          if (!done.isCompleted) done.complete();
        });
        if (!done.isCompleted) done.complete();
      },
      (error) {
        debugPrint('Consent info: ${error.message}');
        if (!done.isCompleted) done.complete();
      },
    );
    return done.future;
  }

  // ---- Interstitial ----

  void _loadInterstitial() {
    if (!_adsReady.value || _interstitial != null || _loadingInterstitial) {
      return;
    }
    _loadingInterstitial = true;
    InterstitialAd.load(
      adUnitId: AdConfig.interstitialUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _loadingInterstitial = false;
          _interstitial = ad;
        },
        onAdFailedToLoad: (error) {
          _loadingInterstitial = false;
          debugPrint('Interstitial failed to load: ${error.message}');
          Timer(AdConfig.retryDelay, _loadInterstitial);
        },
      ),
    );
  }

  @override
  Future<void> showInterstitial() {
    final ad = _interstitial;
    if (ad == null) {
      _loadInterstitial();
      return Future.value();
    }
    _interstitial = null;
    final closed = Completer<void>();
    void finish() {
      ad.dispose();
      if (!closed.isCompleted) closed.complete();
      _loadInterstitial();
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (_) => finish(),
      onAdFailedToShowFullScreenContent: (_, _) => finish(),
    );
    ad.show();
    return closed.future;
  }

  // ---- Rewarded ----

  void _loadRewarded() {
    if (!_adsReady.value || _rewarded != null || _loadingRewarded) return;
    _loadingRewarded = true;
    RewardedAd.load(
      adUnitId: AdConfig.rewardedUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _loadingRewarded = false;
          _rewarded = ad;
          _rewardedReady.value = true;
        },
        onAdFailedToLoad: (error) {
          _loadingRewarded = false;
          debugPrint('Rewarded failed to load: ${error.message}');
          // One pending retry at most, however often the player taps.
          _rewardedRetry?.cancel();
          _rewardedRetry = Timer(AdConfig.retryDelay, _loadRewarded);
        },
      ),
    );
  }

  @override
  Future<bool> showRewarded() {
    final ad = _rewarded;
    if (ad == null) {
      // Start-up may have failed (e.g. first launch offline): try again.
      _adsReady.value ? _loadRewarded() : unawaited(init());
      return Future.value(false);
    }
    _rewarded = null;
    _rewardedReady.value = false;
    var earned = false;
    final closed = Completer<bool>();
    void finish() {
      ad.dispose();
      if (!closed.isCompleted) closed.complete(earned);
      _loadRewarded();
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (_) => finish(),
      onAdFailedToShowFullScreenContent: (_, _) => finish(),
    );
    ad.show(onUserEarnedReward: (_, _) => earned = true);
    return closed.future;
  }

  // ---- Banner ----

  @override
  Widget banner(BuildContext context) => ValueListenableBuilder(
    valueListenable: _adsReady,
    builder: (context, ready, _) =>
        ready ? const _GoogleBanner() : const SizedBox.shrink(),
  );
}

/// Screen-wide adaptive banner. Reserves its height while loading and
/// collapses if no ad can be loaded.
class _GoogleBanner extends StatefulWidget {
  const _GoogleBanner();

  @override
  State<_GoogleBanner> createState() => _GoogleBannerState();
}

class _GoogleBannerState extends State<_GoogleBanner> {
  BannerAd? _ad;
  AdSize? _size;
  bool _loaded = false;
  bool _failed = false;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _load(MediaQuery.sizeOf(context).width.truncate());
  }

  Future<void> _load(int width) async {
    final size = await AdSize.getLargeAnchoredAdaptiveBannerAdSize(width);
    if (!mounted) return;
    if (size == null) {
      setState(() => _failed = true);
      return;
    }
    setState(() => _size = size);
    _ad = BannerAd(
      adUnitId: AdConfig.bannerUnitId,
      size: size,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          _ad = null;
          if (mounted) setState(() => _failed = true);
        },
      ),
    )..load();
  }

  @override
  void dispose() {
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = _size;
    if (_failed || size == null) return const SizedBox.shrink();
    return SizedBox(
      key: const ValueKey('ad-banner'),
      width: size.width.toDouble(),
      height: size.height.toDouble(),
      child: _loaded && _ad != null ? AdWidget(ad: _ad!) : null,
    );
  }
}
