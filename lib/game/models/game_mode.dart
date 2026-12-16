/// Game modes. The game has a single mode, Classic; saves and best scores
/// are still keyed by mode so the format stays stable.
enum GameMode {
  classic('classic');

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
