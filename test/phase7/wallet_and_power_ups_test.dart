import 'package:flutter_test/flutter_test.dart';
import 'package:jewel_lines/app/app_services.dart';
import 'package:jewel_lines/data/local/key_value_store.dart';
import 'package:jewel_lines/data/models/game_snapshot.dart';
import 'package:jewel_lines/data/models/shop_catalog.dart';
import 'package:jewel_lines/data/repositories/wallet_repository.dart';
import 'package:jewel_lines/game/controllers/game_controller.dart';
import 'package:jewel_lines/game/models/board.dart';
import 'package:jewel_lines/game/models/grid_point.dart';
import 'package:jewel_lines/game/models/jewel_color.dart';
import 'package:jewel_lines/game/models/piece.dart';
import 'package:jewel_lines/game/models/piece_catalogue.dart';
import 'package:jewel_lines/game/models/power_up.dart';
import 'package:jewel_lines/game/rendering/block_theme.dart';

import '../helpers/boards.dart';

Piece p(int id, String shape) =>
    Piece(id: id, shape: PieceCatalogue.byId(shape)!, color: JewelColor.ruby);

WalletRepository walletWith(int coins) {
  final store = InMemoryKeyValueStore()
    ..values['wallet.coins'] = coins
    ..values['wallet.welcome_given'] = 1;
  return WalletRepository(store);
}

void main() {
  group('Prices', () {
    test('themes: Jewel free, then 150 to 600 coins', () {
      expect(ShopCatalog.themePrices, {
        'jewel': 0,
        'candy': 150,
        'wood': 200,
        'neon': 300,
        'ocean': 400,
        'galaxy': 500,
        'gold': 600,
      });
      // Every theme has a price, and the Shop lists them cheapest first.
      final prices = [
        for (final t in BlockTheme.all) ShopCatalog.themePrice(t.id)!,
      ];
      expect(prices, [...prices]..sort());
    });

    test('new themes can be bought and equipped', () {
      final store = InMemoryKeyValueStore()
        ..values['wallet.coins'] = 1500
        ..values['wallet.welcome_given'] = 1;
      final services = AppServices.withStore(store);
      for (final id in ['ocean', 'galaxy', 'gold']) {
        expect(services.wallet.buyTheme(id), PurchaseResult.purchased);
        expect(services.equipTheme(id), isTrue);
        expect(services.blockTheme.id, id);
      }
      expect(services.wallet.coins, 0);
    });

    test('power-ups: Bomb 120, Shuffle 80', () {
      expect(PowerUp.bomb.price, 120);
      expect(PowerUp.shuffle.price, 80);
    });
  });

  group('WalletRepository', () {
    test('gives 100 welcome coins exactly once', () {
      final store = InMemoryKeyValueStore();
      final first = WalletRepository(store);
      expect(first.coins, 100);
      expect(store.values['wallet.coins'], 100);
      // Relaunch: no second gift.
      expect(WalletRepository(store).coins, 100);
      // Even after spending everything.
      store.values['wallet.coins'] = 0;
      expect(WalletRepository(store).coins, 0);
    });

    test('starts owning only the free Jewel theme', () {
      final w = WalletRepository(InMemoryKeyValueStore());
      for (final id in ShopCatalog.themePrices.keys) {
        expect(w.ownsTheme(id), id == 'jewel', reason: id);
      }
    });

    test('buying a theme charges once, saves, and refuses repeats', () {
      final store = InMemoryKeyValueStore()
        ..values['wallet.coins'] = 400
        ..values['wallet.welcome_given'] = 1;
      final w = WalletRepository(store);
      var notified = 0;
      w.addListener(() => notified++);

      expect(w.buyTheme('candy'), PurchaseResult.purchased);
      expect(w.coins, 250);
      expect(w.ownsTheme('candy'), isTrue);
      expect(notified, 1);
      // A double tap can't charge twice.
      expect(w.buyTheme('candy'), PurchaseResult.alreadyOwned);
      expect(w.coins, 250);

      final reloaded = WalletRepository(store);
      expect(reloaded.coins, 250);
      expect(reloaded.ownsTheme('candy'), isTrue);
    });

    test('not enough coins: nothing changes', () {
      final w = walletWith(100); // just the welcome gift
      expect(w.buyTheme('candy'), PurchaseResult.notEnoughCoins);
      expect(w.buyPowerUp(PowerUp.bomb), PurchaseResult.notEnoughCoins);
      expect(w.coins, 100);
      expect(w.ownsTheme('candy'), isFalse);
      expect(w.stock(PowerUp.bomb), 0);
    });

    test('exact balance is enough', () {
      final w = walletWith(300);
      expect(w.buyTheme('neon'), PurchaseResult.purchased);
      expect(w.coins, 0);
    });

    test('Jewel is already owned; unknown themes cannot be bought', () {
      final w = walletWith(500);
      expect(w.buyTheme('jewel'), PurchaseResult.alreadyOwned);
      expect(w.buyTheme('rainbow'), PurchaseResult.unknownItem);
      expect(w.coins, 500);
    });

    test('power-ups: buy adds stock, consume removes it, both saved', () {
      final store = InMemoryKeyValueStore()
        ..values['wallet.coins'] = 300
        ..values['wallet.welcome_given'] = 1;
      final w = WalletRepository(store);
      expect(w.buyPowerUp(PowerUp.bomb), PurchaseResult.purchased);
      expect(w.buyPowerUp(PowerUp.shuffle), PurchaseResult.purchased);
      expect(w.buyPowerUp(PowerUp.shuffle), PurchaseResult.purchased);
      expect(w.coins, 300 - 120 - 80 - 80);
      expect(w.stock(PowerUp.bomb), 1);
      expect(w.stock(PowerUp.shuffle), 2);

      expect(w.consumePowerUp(PowerUp.bomb), isTrue);
      expect(w.consumePowerUp(PowerUp.bomb), isFalse); // none left
      expect(w.stock(PowerUp.bomb), 0);

      final reloaded = WalletRepository(store);
      expect(reloaded.stock(PowerUp.bomb), 0);
      expect(reloaded.stock(PowerUp.shuffle), 2);
      expect(reloaded.coins, 20);
    });

    test('ignores unknown theme IDs in a saved list', () {
      final store = InMemoryKeyValueStore()
        ..values['wallet.themes'] = 'wood,???,'
        ..values['wallet.welcome_given'] = 1;
      final w = WalletRepository(store);
      expect(w.ownsTheme('wood'), isTrue);
      expect(w.ownsTheme('???'), isFalse);
    });
  });

  group('AppServices themes', () {
    test('an equipped theme that is not owned falls back to Jewel', () {
      final store = InMemoryKeyValueStore()
        ..values['settings.blockTheme'] = 'neon';
      final services = AppServices.withStore(store);
      expect(services.settings.value.blockThemeId, 'jewel');
      expect(services.blockTheme.id, 'jewel');
    });

    test('equipTheme only equips owned themes', () {
      final services = AppServices.withStore(InMemoryKeyValueStore());
      expect(services.equipTheme('wood'), isFalse);
      expect(services.settings.value.blockThemeId, 'jewel');
      services.wallet.buyTheme('candy'); // 100 coins: not enough
      expect(services.equipTheme('candy'), isFalse);
    });
  });

  group('Bomb', () {
    test('clears a 3×3 area centred on the tapped cell', () {
      final board = boardFrom(List.filled(8, '#######.'));
      final game = GameController(
        board: board,
        tray: [p(1, 'domino'), p(2, 'single'), p(3, 'single')],
      );
      final scoreBefore = game.score;
      expect(game.useBomb(const GridPoint(3, 3)), isTrue);
      for (var y = 0; y < 8; y++) {
        for (var x = 0; x < 7; x++) {
          final inArea = x >= 2 && x <= 4 && y >= 2 && y <= 4;
          expect(game.board.isOccupied(x, y), !inArea, reason: '($x,$y)');
        }
      }
      expect(game.score, scoreBefore); // no points for blasting
      expect(game.hasUsed(PowerUp.bomb), isTrue);
    });

    test('the area moves inside the board at edges and corners', () {
      final game = GameController();
      expect(game.bombArea(const GridPoint(0, 0)).toSet(), {
        for (var y = 0; y < 3; y++)
          for (var x = 0; x < 3; x++) GridPoint(x, y),
      });
      expect(game.bombArea(const GridPoint(7, 7)).toSet(), {
        for (var y = 5; y < 8; y++)
          for (var x = 5; x < 8; x++) GridPoint(x, y),
      });
      expect(game.bombArea(const GridPoint(7, 0)), hasLength(9));
    });

    test('once per game; never wasted on an empty area or off the board', () {
      final game = GameController(board: boardFrom(['#', '#', '#']));
      expect(game.useBomb(const GridPoint(6, 6)), isFalse); // empty
      expect(game.useBomb(const GridPoint(-1, 0)), isFalse);
      expect(game.useBomb(const GridPoint(8, 0)), isFalse);
      expect(game.hasUsed(PowerUp.bomb), isFalse);
      expect(game.useBomb(const GridPoint(0, 1)), isTrue);
      expect(game.board.isEmpty, isTrue);
      game.debugSetBoard(boardFrom(['#']));
      expect(game.useBomb(const GridPoint(0, 0)), isFalse); // used already
    });

    test('can rescue a game that is over', () {
      final game = GameController(
        board: onlyDominoFits(),
        tray: [p(1, 'line5'), p(2, 'big_square'), null],
      );
      expect(game.isGameOver, isTrue);
      expect(game.useBomb(const GridPoint(4, 4)), isTrue);
      expect(game.isGameOver, isFalse);
    });
  });

  group('Shuffle', () {
    test('deals three new pieces, once per game', () {
      final game = GameController(tray: [p(1, 'square'), null, null]);
      expect(game.useShuffle(), isTrue);
      expect(game.tray.whereType<Piece>(), hasLength(3));
      expect(game.tray.every((x) => x!.id > 1), isTrue);
      expect(game.hasUsed(PowerUp.shuffle), isTrue);
      expect(game.useShuffle(), isFalse);
    });

    test('rescues a stuck game when anything can fit', () {
      final game = GameController(
        board: onlyDominoFits(),
        tray: [p(1, 'line5'), p(2, 'big_square'), null],
      );
      expect(game.isGameOver, isTrue);
      expect(game.useShuffle(), isTrue);
      expect(game.isGameOver, isFalse);
    });

    test('a new game makes both power-ups available again', () {
      final game = GameController(board: boardFrom(['#']));
      game.useShuffle();
      game.useBomb(const GridPoint(0, 0));
      game.newGame();
      expect(game.hasUsed(PowerUp.bomb), isFalse);
      expect(game.hasUsed(PowerUp.shuffle), isFalse);
    });
  });

  group('Saving', () {
    test('used power-ups survive save and restore', () {
      final game = GameController();
      game.useShuffle();
      final json = game.snapshot().toJson();
      expect(json['powerUps'], ['shuffle']);
      final restored = GameController.restore(GameSnapshot.fromJson(json)!);
      expect(restored.hasUsed(PowerUp.shuffle), isTrue);
      expect(restored.hasUsed(PowerUp.bomb), isFalse);
    });

    test('saves from before power-ups existed still load', () {
      final json = GameController(board: Board.empty()).snapshot().toJson()
        ..remove('powerUps');
      final snapshot = GameSnapshot.fromJson(json);
      expect(snapshot, isNotNull);
      expect(snapshot!.usedPowerUps, isEmpty);
    });

    test('an unknown power-up ID rejects the save', () {
      final json = GameController().snapshot().toJson()
        ..['powerUps'] = ['laser'];
      expect(GameSnapshot.fromJson(json), isNull);
    });
  });
}
