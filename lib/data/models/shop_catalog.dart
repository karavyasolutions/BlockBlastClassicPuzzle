/// Coin prices and rewards. Coins are separate from score: playing a game
/// never awards coins.
abstract final class ShopCatalog {
  /// One-time welcome gift on the very first launch.
  static const int welcomeCoins = 100;

  /// Coins for watching one rewarded ad to the end.
  static const int adRewardCoins = 10;

  /// The theme every player owns from the start.
  static const String freeThemeId = 'jewel';

  /// Theme prices in coins (Jewel is free).
  static const Map<String, int> themePrices = {
    'jewel': 0,
    'candy': 150,
    'wood': 200,
    'neon': 300,
    'ocean': 400,
    'galaxy': 500,
    'gold': 600,
  };

  /// Price of theme [id], or `null` for an unknown theme.
  static int? themePrice(String id) => themePrices[id];
}
