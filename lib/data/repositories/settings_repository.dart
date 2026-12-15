import 'package:flutter/foundation.dart';

import '../../game/controllers/drag_controller.dart';
import '../local/key_value_store.dart';
import '../models/game_settings.dart';

/// Loads, saves and broadcasts [GameSettings]. Every change is persisted
/// right away and listeners (screens, audio, haptics) update immediately.
class SettingsRepository extends ChangeNotifier {
  SettingsRepository(this._store) : _value = _load(_store);

  final KeyValueStore _store;
  GameSettings _value;

  GameSettings get value => _value;

  static const _tutorialSeenKey = 'tutorial_seen';
  static const _prefix = 'settings.';

  /// Whether the How To Play tutorial has been shown at least once.
  bool get tutorialSeen => _store.getInt(_tutorialSeenKey) == 1;

  Future<void> markTutorialSeen() => _store.setInt(_tutorialSeenKey, 1);

  /// Applies [change] and saves it.
  Future<void> update(GameSettings Function(GameSettings) change) async {
    final next = change(_value);
    if (next == _value) return;
    _value = next;
    notifyListeners();
    await _save(next);
  }

  static GameSettings _load(KeyValueStore store) {
    const d = GameSettings();
    bool flag(String key, bool fallback) {
      final v = store.getInt('$_prefix$key');
      return v == null ? fallback : v == 1;
    }

    final liftName = store.getString('${_prefix}pieceLift');
    final lift = PieceLift.values.where((l) => l.name == liftName);
    return GameSettings(
      soundEffects: flag('soundEffects', d.soundEffects),
      music: flag('music', d.music),
      vibration: flag('vibration', d.vibration),
      colorBlindSymbols: flag('colorBlindSymbols', d.colorBlindSymbols),
      reduceEffects: flag('reduceEffects', d.reduceEffects),
      showDropPreview: flag('showDropPreview', d.showDropPreview),
      pieceLift: lift.isEmpty ? d.pieceLift : lift.first,
      blockThemeId: store.getString('${_prefix}blockTheme') ?? d.blockThemeId,
    );
  }

  Future<void> _save(GameSettings s) async {
    Future<void> flag(String key, bool v) =>
        _store.setInt('$_prefix$key', v ? 1 : 0);
    await Future.wait([
      flag('soundEffects', s.soundEffects),
      flag('music', s.music),
      flag('vibration', s.vibration),
      flag('colorBlindSymbols', s.colorBlindSymbols),
      flag('reduceEffects', s.reduceEffects),
      flag('showDropPreview', s.showDropPreview),
      _store.setString('${_prefix}pieceLift', s.pieceLift.name),
      _store.setString('${_prefix}blockTheme', s.blockThemeId),
    ]);
  }
}
