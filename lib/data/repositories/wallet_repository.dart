import 'package:flutter/foundation.dart';

import '../../game/models/power_up.dart';
import '../local/key_value_store.dart';
import '../models/shop_catalog.dart';

/// Result of a purchase attempt.
enum PurchaseResult { purchased, alreadyOwned, notEnoughCoins, unknownItem }

/// The player's coins, owned themes and power-up stock.
///
/// Every change happens synchronously in memory before it is saved, so a
/// repeated tap sees the updated state and can never charge twice. Coins
/// are only deducted when the purchase succeeds.
class WalletRepository extends ChangeNotifier {
  WalletRepository(this._store)
    : _coins = _store.getInt(_coinsKey) ?? 0,
      _themes = _loadThemes(_store),
      _stock = {
        for (final p in PowerUp.values)
          p: _store.getInt('$_powerUpPrefix${p.id}') ?? 0,
      } {
    _grantWelcomeGift();
  }

  final KeyValueStore _store;
  int _coins;
  final Set<String> _themes;
  final Map<PowerUp, int> _stock;
  int _revision = 0;

  static const _coinsKey = 'wallet.coins';
  static const _welcomeKey = 'wallet.welcome_given';
  static const _themesKey = 'wallet.themes';
  static const _powerUpPrefix = 'wallet.powerup.';

  int get coins => _coins;

  /// Changes on every update (lets widgets notice wallet changes cheaply).
  int get revision => _revision;

  bool ownsTheme(String id) => _themes.contains(id);

  /// How many of [powerUp] the player has in stock.
  int stock(PowerUp powerUp) => _stock[powerUp] ?? 0;

  bool canAfford(int price) => _coins >= price;

  /// Adds earned coins (e.g. after a rewarded ad).
  void addCoins(int amount) {
    if (amount <= 0) return;
    _coins += amount;
    _changed();
    _store.setInt(_coinsKey, _coins);
  }

  /// Buys theme [id]. Does nothing if already owned or too expensive.
  PurchaseResult buyTheme(String id) {
    final price = ShopCatalog.themePrice(id);
    if (price == null) return PurchaseResult.unknownItem;
    if (_themes.contains(id)) return PurchaseResult.alreadyOwned;
    if (!canAfford(price)) return PurchaseResult.notEnoughCoins;
    _coins -= price;
    _themes.add(id);
    _changed();
    _store.setInt(_coinsKey, _coins);
    _store.setString(_themesKey, _themes.join(','));
    return PurchaseResult.purchased;
  }

  /// Buys one [powerUp] and adds it to the stock.
  PurchaseResult buyPowerUp(PowerUp powerUp) {
    if (!canAfford(powerUp.price)) return PurchaseResult.notEnoughCoins;
    _coins -= powerUp.price;
    _stock[powerUp] = stock(powerUp) + 1;
    _changed();
    _store.setInt(_coinsKey, _coins);
    _saveStock(powerUp);
    return PurchaseResult.purchased;
  }

  /// Takes one [powerUp] from the stock. Returns false if there is none.
  bool consumePowerUp(PowerUp powerUp) {
    if (stock(powerUp) <= 0) return false;
    _stock[powerUp] = stock(powerUp) - 1;
    _changed();
    _saveStock(powerUp);
    return true;
  }

  void _grantWelcomeGift() {
    if (_store.getInt(_welcomeKey) == 1) return;
    _coins += ShopCatalog.welcomeCoins;
    _store.setInt(_coinsKey, _coins);
    _store.setInt(_welcomeKey, 1);
  }

  void _saveStock(PowerUp p) =>
      _store.setInt('$_powerUpPrefix${p.id}', stock(p));

  void _changed() {
    _revision++;
    notifyListeners();
  }

  static Set<String> _loadThemes(KeyValueStore store) {
    final saved = store.getString(_themesKey);
    return {
      ShopCatalog.freeThemeId,
      if (saved != null)
        ...saved
            .split(',')
            .where((id) => ShopCatalog.themePrices.containsKey(id)),
    };
  }
}
