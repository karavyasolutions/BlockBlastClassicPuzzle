import '../../data/local/key_value_store.dart';
import 'ad_config.dart';

/// Decides which Game Overs show a full-screen ad: one in every
/// [AdConfig.gameOversPerAd]. The count is saved, so it carries on after the
/// app restarts.
class GameOverAdCounter {
  GameOverAdCounter(this._store) : _count = _store.getInt(_key) ?? 0;

  final KeyValueStore _store;
  int _count;

  static const _key = 'ads.game_overs_since_ad';

  void recordGameOver() => _save(_count + 1);

  /// Whether an ad is due now; if so, starts counting again. An ad skipped
  /// because the player left quickly stays due for the next Game Over.
  bool takeDueAd() {
    if (_count < AdConfig.gameOversPerAd) return false;
    _save(0);
    return true;
  }

  void _save(int count) {
    _count = count;
    _store.setInt(_key, count);
  }
}
