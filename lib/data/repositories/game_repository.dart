import 'dart:convert';

import '../../game/models/game_mode.dart';
import '../local/key_value_store.dart';
import '../models/game_snapshot.dart';

/// Saves and restores best scores (per mode) and the active game.
class GameRepository {
  GameRepository(this._store);

  final KeyValueStore _store;

  static String _bestKey(GameMode mode) => 'best_score.${mode.storageKey}';
  static String _activeKey(GameMode mode) => 'active_game.${mode.storageKey}';

  int bestScore(GameMode mode) => _store.getInt(_bestKey(mode)) ?? 0;

  /// Stores [score] only if it beats the saved best.
  Future<void> recordScore(GameMode mode, int score) async {
    if (score > bestScore(mode)) await _store.setInt(_bestKey(mode), score);
  }

  /// The saved in-progress game, or `null` if none or unreadable. An
  /// unreadable save is deleted so it can't cause problems again.
  GameSnapshot? loadActiveGame(GameMode mode) {
    final raw = _store.getString(_activeKey(mode));
    if (raw == null) return null;
    GameSnapshot? snapshot;
    try {
      snapshot = GameSnapshot.fromJson(jsonDecode(raw));
    } on FormatException {
      snapshot = null;
    }
    if (snapshot == null || snapshot.mode != mode) {
      _store.remove(_activeKey(mode));
      return null;
    }
    return snapshot;
  }

  Future<void> saveActiveGame(GameSnapshot snapshot) => _store.setString(
    _activeKey(snapshot.mode),
    jsonEncode(snapshot.toJson()),
  );

  Future<void> clearActiveGame(GameMode mode) =>
      _store.remove(_activeKey(mode));
}
