import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/ads/ad_service.dart';
import '../core/ads/game_over_ad_counter.dart';
import '../core/ads/google_ad_service.dart';

import '../core/audio/game_audio.dart';
import '../core/audio/sound_backend.dart';
import '../core/haptics/game_haptics.dart';
import '../data/local/key_value_store.dart';
import '../data/repositories/game_repository.dart';
import '../data/models/shop_catalog.dart';
import '../data/repositories/settings_repository.dart';
import '../data/repositories/wallet_repository.dart';
import '../game/rendering/block_theme.dart';

/// App-wide services, created once during the splash screen.
class AppServices {
  AppServices({
    required this.games,
    required this.settings,
    required this.wallet,
    required this.audio,
    required this.haptics,
    required this.ads,
    required this.gameOverAds,
  });

  /// Opens local storage and audio. Neither may block play: without
  /// storage the game runs unsaved; without audio it runs silently.
  static Future<AppServices> load() async {
    KeyValueStore store;
    try {
      store = await SharedPreferencesStore.create();
    } catch (e) {
      debugPrint('Local storage unavailable, progress will not be saved: $e');
      store = InMemoryKeyValueStore();
    }
    final services = AppServices.withStore(
      store,
      sound: AudioplayersSoundBackend(),
      ads: GoogleAdService(),
    );
    await services.audio.init();
    // Not awaited: consent and ad loading must never delay the game.
    unawaited(services.ads.init());
    return services;
  }

  /// Services over [store]. Tests pass a [RecordingSoundBackend] (default)
  /// and may force [reduceEffects] for calm, settle-able visuals.
  factory AppServices.withStore(
    KeyValueStore store, {
    SoundBackend? sound,
    HapticPerformer? haptics,
    bool? reduceEffects,
    AdService? ads,
  }) {
    final settings = SettingsRepository(store);
    if (reduceEffects != null) {
      settings.update((s) => s.copyWith(reduceEffects: reduceEffects));
    }
    final wallet = WalletRepository(store);
    // A theme picked before themes had to be bought falls back to the free
    // one until it is bought.
    if (!wallet.ownsTheme(settings.value.blockThemeId)) {
      settings.update((s) => s.copyWith(blockThemeId: ShopCatalog.freeThemeId));
    }
    return AppServices(
      games: GameRepository(store),
      settings: settings,
      wallet: wallet,
      audio: GameAudio(
        backend: sound ?? RecordingSoundBackend(),
        settings: settings,
      ),
      haptics: GameHaptics(settings: settings, perform: haptics),
      ads: ads ?? FakeAdService(),
      gameOverAds: GameOverAdCounter(store),
    );
  }

  final GameRepository games;
  final SettingsRepository settings;
  final WalletRepository wallet;
  final GameAudio audio;
  final GameHaptics haptics;
  final AdService ads;
  final GameOverAdCounter gameOverAds;
  bool _watchingAd = false;

  /// Plays a rewarded ad; adds the coins only if the player earned them.
  /// Returns the coins added (0 if closed early, unavailable or already
  /// playing).
  Future<int> watchAdForCoins() async {
    if (_watchingAd) return 0;
    _watchingAd = true;
    try {
      if (!await ads.showRewarded()) return 0;
      wallet.addCoins(ShopCatalog.adRewardCoins);
      return ShopCatalog.adRewardCoins;
    } finally {
      _watchingAd = false;
    }
  }

  /// Runs [watchAdForCoins] for a "Watch ad" button and returns the message
  /// to show the player, or `null` if an ad is already playing.
  Future<String?> watchAdWithMessage() async {
    if (_watchingAd) return null;
    final ready = ads.rewardedReady.value;
    final coins = await watchAdForCoins();
    if (coins > 0) {
      audio.purchase();
      return '+$coins coins! Thanks for watching.';
    }
    return ready
        ? 'No coins this time: the ad was closed early.'
        : 'No ad available right now. Please try again in a moment.';
  }

  bool get reduceEffects => settings.value.reduceEffects;

  /// Equipped block theme, with colour-blind symbols if enabled.
  BlockTheme get blockTheme => BlockTheme.byId(
    wallet.ownsTheme(settings.value.blockThemeId)
        ? settings.value.blockThemeId
        : ShopCatalog.freeThemeId,
  ).withSymbols(settings.value.colorBlindSymbols);

  /// Equips theme [id] if the player owns it. Returns whether it did.
  bool equipTheme(String id) {
    if (!wallet.ownsTheme(id)) return false;
    settings.update((s) => s.copyWith(blockThemeId: id));
    return true;
  }
}

/// Makes [AppServices] available to every route.
///
/// Dependents also rebuild whenever settings or the wallet change, so every
/// screen applies new settings and coin balances immediately.
class AppScope extends InheritedWidget {
  AppScope({super.key, required this.services, required super.child})
    : _settings = services.settings.value,
      _walletRevision = services.wallet.revision;

  final AppServices services;
  final Object _settings;
  final int _walletRevision;

  static AppServices of(BuildContext context) {
    final services = maybeOf(context);
    assert(services != null, 'No AppScope above this context.');
    return services!;
  }

  /// `null` outside the app shell (e.g. isolated widget tests).
  static AppServices? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()?.services;

  @override
  bool updateShouldNotify(AppScope oldWidget) =>
      oldWidget.services != services ||
      oldWidget._settings != _settings ||
      oldWidget._walletRevision != _walletRevision;
}
