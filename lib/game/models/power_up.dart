/// Power-ups bought in the Shop with coins and used during a game.
///
/// Each kind can be used at most once per game. IDs are persisted.
enum PowerUp {
  bomb(
    id: 'bomb',
    label: 'Bomb',
    description: 'Blast away a 3×3 area of blocks',
    price: 120,
  ),
  shuffle(
    id: 'shuffle',
    label: 'Shuffle',
    description: 'Swap your pieces for three new ones',
    price: 80,
  );

  const PowerUp({
    required this.id,
    required this.label,
    required this.description,
    required this.price,
  });

  /// Stable ID, safe to persist.
  final String id;
  final String label;
  final String description;

  /// Price in coins.
  final int price;

  static PowerUp? fromId(String id) {
    for (final p in values) {
      if (p.id == id) return p;
    }
    return null;
  }
}
