/// Game modes. Only Classic is playable so far; the others arrive in
/// Phase 9. Each mode keeps its own best score.
enum GameMode {
  classic('classic'),
  adventure('adventure'),
  daily('daily'),
  timeRush('time_rush');

  const GameMode(this.storageKey);

  /// Stable key for save files — never rename.
  final String storageKey;

  static GameMode? fromStorageKey(String key) {
    for (final mode in values) {
      if (mode.storageKey == key) return mode;
    }
    return null;
  }
}
