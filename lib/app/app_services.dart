import 'package:material_ui/material_ui.dart';

import '../core/audio/game_audio.dart';
import '../core/audio/sound_backend.dart';
import '../core/haptics/game_haptics.dart';
import '../data/local/key_value_store.dart';
import '../data/repositories/game_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../game/rendering/block_theme.dart';

/// App-wide services, created once during the splash screen.
class AppServices {
  AppServices({
    required this.games,
    required this.settings,
    required this.audio,
    required this.haptics,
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
    );
    await services.audio.init();
    return services;
  }

  /// Services over [store]. Tests pass a [RecordingSoundBackend] (default)
  /// and may force [reduceEffects] for calm, settle-able visuals.
  factory AppServices.withStore(
    KeyValueStore store, {
    SoundBackend? sound,
    HapticPerformer? haptics,
    bool? reduceEffects,
  }) {
    final settings = SettingsRepository(store);
    if (reduceEffects != null) {
      settings.update((s) => s.copyWith(reduceEffects: reduceEffects));
    }
    return AppServices(
      games: GameRepository(store),
      settings: settings,
      audio: GameAudio(
        backend: sound ?? RecordingSoundBackend(),
        settings: settings,
      ),
      haptics: GameHaptics(settings: settings, perform: haptics),
    );
  }

  final GameRepository games;
  final SettingsRepository settings;
  final GameAudio audio;
  final GameHaptics haptics;

  bool get reduceEffects => settings.value.reduceEffects;

  /// Equipped block theme, with colour-blind symbols if enabled.
  BlockTheme get blockTheme =>
      BlockTheme.byId(settings.value.blockThemeId)
          .withSymbols(settings.value.colorBlindSymbols);
}

/// Makes [AppServices] available to every route.
///
/// Dependents also rebuild whenever settings change, so every screen
/// applies new settings immediately.
class AppScope extends InheritedWidget {
  AppScope({super.key, required this.services, required super.child})
    : _settings = services.settings.value;

  final AppServices services;
  final Object _settings;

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
      oldWidget.services != services || oldWidget._settings != _settings;
}
