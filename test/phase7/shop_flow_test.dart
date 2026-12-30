import 'package:flutter_test/flutter_test.dart';
import 'package:jewel_lines/app/app.dart';
import 'package:jewel_lines/app/app_services.dart';
import 'package:jewel_lines/core/audio/sound_backend.dart';
import 'package:jewel_lines/data/local/key_value_store.dart';
import 'package:jewel_lines/data/models/game_snapshot.dart';
import 'package:jewel_lines/data/repositories/game_repository.dart';
import 'package:jewel_lines/features/game_over/game_over_overlay.dart';
import 'package:jewel_lines/features/shop/shop_screen.dart';
import 'package:jewel_lines/game/logic/scoring_service.dart';
import 'package:jewel_lines/game/models/board.dart';
import 'package:jewel_lines/game/models/game_mode.dart';
import 'package:jewel_lines/game/models/jewel_color.dart';
import 'package:jewel_lines/game/models/piece.dart';
import 'package:jewel_lines/game/models/piece_catalogue.dart';
import 'package:jewel_lines/game/models/power_up.dart';
import 'package:jewel_lines/game/rendering/board_painter.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/boards.dart';

Piece p(int id, String shape) =>
    Piece(id: id, shape: PieceCatalogue.byId(shape)!, color: JewelColor.ruby);

class Harness {
  Harness({int? coins, int bombs = 0, int shuffles = 0})
    : store = InMemoryKeyValueStore()..values['tutorial_seen'] = 1 {
    if (coins != null) {
      store.values['wallet.coins'] = coins;
      store.values['wallet.welcome_given'] = 1;
    }
    store.values['wallet.powerup.bomb'] = bombs;
    store.values['wallet.powerup.shuffle'] = shuffles;
  }

  final InMemoryKeyValueStore store;
  final sound = RecordingSoundBackend();
  late AppServices services;

  Future<void> launch(WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      PlocksyBlocksApp(
        loadServices: () async => services = AppServices.withStore(
          store,
          sound: sound,
          reduceEffects: true,
        ),
        splashMinDuration: Duration.zero,
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.pumpAndSettle();
  }

  Future<void> saveGame(Board board, List<Piece?> tray) =>
      GameRepository(store).saveActiveGame(
        GameSnapshot(
          mode: GameMode.classic,
          board: board,
          tray: tray,
          score: 40,
          linesCleared: 0,
          combo: ComboState.none,
          nextPieceId: 4,
        ),
      );
}

Future<void> tapKey(WidgetTester tester, String key) async {
  final finder = find.byKey(ValueKey(key));
  // Long lists build items lazily: scroll until it exists (down, then up).
  if (finder.evaluate().isEmpty) {
    final list = find.byType(Scrollable).first;
    try {
      await tester.scrollUntilVisible(finder, 200, scrollable: list);
    } on StateError {
      await tester.scrollUntilVisible(finder, -200, scrollable: list);
    }
  }
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(ValueKey(key)));
  await tester.pumpAndSettle();
}

/// The balance shown in a coin pill (its last text; the first is the coin).
String coinText(WidgetTester tester, String key) => tester
    .widget<Text>(
      find
          .descendant(
            of: find.byKey(ValueKey(key)),
            matching: find.byType(Text),
          )
          .last,
    )
    .data!;

/// Centre of board cell (x, y) on screen while the Bomb is armed.
Offset cellCentre(WidgetTester tester, int x, int y) {
  final r = tester.getRect(find.byKey(const ValueKey('bomb-target')));
  final g = BoardPainter.gridRect(r.size).shift(r.topLeft);
  final side = g.width / 8;
  return Offset(g.left + (x + 0.5) * side, g.top + (y + 0.5) * side);
}

void main() {
  testWidgets('first launch shows 100 coins; Shop opens from Home', (
    tester,
  ) async {
    final h = Harness();
    await h.launch(tester);
    expect(coinText(tester, 'home-coins'), '100');
    await tapKey(tester, 'shop');
    expect(find.byType(ShopScreen), findsOneWidget);
    expect(coinText(tester, 'shop-coins'), '100');
    // Rewarded-ad offer (test ads are ready).
    expect(find.byKey(const ValueKey('shop-watch-ad')), findsOneWidget);
  });

  testWidgets('buying a theme: confirm, charge once, equip', (tester) async {
    final h = Harness(coins: 200);
    await h.launch(tester);
    await tapKey(tester, 'shop');

    // Cancel first: nothing is charged.
    await tapKey(tester, 'shop-theme-candy');
    await tapKey(tester, 'cancel-buy');
    expect(h.services.wallet.coins, 200);
    expect(h.services.wallet.ownsTheme('candy'), isFalse);

    await tapKey(tester, 'shop-theme-candy');
    await tapKey(tester, 'confirm-buy');
    expect(h.services.wallet.coins, 50);
    expect(h.services.settings.value.blockThemeId, 'candy');
    expect(coinText(tester, 'shop-coins'), '50');
    expect(h.sound.played, contains('perfect.wav'));
    expect(find.text('IN USE'), findsOneWidget);

    // Too expensive now: explains instead of buying.
    await tapKey(tester, 'shop-theme-wood');
    expect(find.byKey(const ValueKey('not-enough-coins')), findsOneWidget);
    expect(
      find.text(
        'Wood theme costs 200 coins.\nYou have 50, so you need 150 more.',
      ),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('confirm-buy')), findsNothing);
    await tapKey(tester, 'not-enough-ok');
    expect(find.byKey(const ValueKey('not-enough-coins')), findsNothing);
    expect(h.services.wallet.coins, 50);

    // Switch back to an owned theme.
    await tapKey(tester, 'shop-theme-jewel');
    expect(h.services.settings.value.blockThemeId, 'jewel');

    // Home shows the new balance.
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(coinText(tester, 'home-coins'), '50');
  });

  testWidgets('buying power-ups adds them to the stock', (tester) async {
    final h = Harness(coins: 250);
    await h.launch(tester);
    await tapKey(tester, 'shop');
    await tapKey(tester, 'tab-powerUps');
    await tapKey(tester, 'shop-buy-bomb');
    await tapKey(tester, 'confirm-buy');
    await tapKey(tester, 'shop-buy-shuffle');
    await tapKey(tester, 'confirm-buy');
    expect(h.services.wallet.coins, 250 - 30 - 30);
    expect(h.services.wallet.stock(PowerUp.bomb), 1);
    expect(h.services.wallet.stock(PowerUp.shuffle), 1);
    expect(find.text('You have: 1'), findsNWidgets(2));
  });

  testWidgets('Bomb in a game: arm, tap blocks, area cleared, stock used', (
    tester,
  ) async {
    final h = Harness(coins: 0, bombs: 2);
    await h.saveGame(boardFrom(List.filled(8, '#######.')), [
      p(1, 'v_domino'),
      p(2, 'single'),
      null,
    ]);
    await h.launch(tester);
    await tapKey(tester, 'play');
    await tapKey(tester, 'continue-game');

    await tapKey(tester, 'powerup-bomb');
    expect(find.text('TAP BLOCKS TO CLEAR!'), findsOneWidget);
    await tester.tapAt(cellCentre(tester, 3, 3));
    await tester.pumpAndSettle();

    final board = h.services.games.loadActiveGame(GameMode.classic)!.board;
    expect(board.isOccupied(3, 3), isFalse);
    expect(board.isOccupied(2, 2), isFalse);
    expect(board.isOccupied(0, 0), isTrue);
    expect(h.services.wallet.stock(PowerUp.bomb), 1);
    expect(h.sound.played, contains('big_clear.wav'));
    expect(find.text('TAP BLOCKS TO CLEAR!'), findsNothing);

    // Once per game, even with one left in stock.
    await tapKey(tester, 'powerup-bomb');
    expect(find.text('Bomb already used this game.'), findsOneWidget);
    expect(find.text('TAP BLOCKS TO CLEAR!'), findsNothing);
    expect(h.services.wallet.stock(PowerUp.bomb), 1);
  });

  testWidgets('Bomb on empty cells is refused and not used up', (tester) async {
    final h = Harness(coins: 0, bombs: 1);
    await h.saveGame(boardFrom(['#']), [p(1, 'square'), null, null]);
    await h.launch(tester);
    await tapKey(tester, 'play');
    await tapKey(tester, 'continue-game');
    await tapKey(tester, 'powerup-bomb');
    await tester.tapAt(cellCentre(tester, 6, 6));
    await tester.pumpAndSettle();
    expect(find.text('Tap where there are blocks to clear!'), findsOneWidget);
    expect(h.services.wallet.stock(PowerUp.bomb), 1);
    // Tap the button again to cancel.
    await tapKey(tester, 'powerup-bomb');
    expect(find.text('TAP BLOCKS TO CLEAR!'), findsNothing);
    expect(h.services.wallet.stock(PowerUp.bomb), 1);
  });

  testWidgets('no stock: buy from the game, then it is used', (tester) async {
    final h = Harness(coins: 20);
    await h.saveGame(Board.empty(), [p(1, 'square'), p(2, 'line3'), null]);
    await h.launch(tester);
    await tapKey(tester, 'play');
    await tapKey(tester, 'continue-game');

    // 30 coins: can't afford, so a popup (not a toast) explains and offers
    // a rewarded ad.
    await tapKey(tester, 'powerup-bomb');
    expect(find.byKey(const ValueKey('not-enough-coins')), findsOneWidget);
    expect(
      find.text('A Bomb costs 30 coins.\nYou have 20, so you need 10 more.'),
      findsOneWidget,
    );
    await tapKey(tester, 'not-enough-watch-ad');
    expect(find.byKey(const ValueKey('not-enough-coins')), findsNothing);
    expect(h.services.wallet.coins, 30); // +10 from the ad
    expect(find.text('TAP BLOCKS TO CLEAR!'), findsNothing); // not bought

    await tapKey(tester, 'powerup-shuffle'); // now affordable: offer to buy
    await tapKey(tester, 'confirm-buy');
    expect(h.services.wallet.coins, 0);
    expect(h.services.wallet.stock(PowerUp.shuffle), 0); // bought and used
    final saved = h.services.games.loadActiveGame(GameMode.classic)!;
    expect(saved.usedPowerUps, {PowerUp.shuffle});
    expect(saved.tray.whereType<Piece>(), hasLength(3));
  });

  testWidgets('Game Over offers owned power-ups to keep going', (tester) async {
    final h = Harness(coins: 0, shuffles: 1);
    await h.saveGame(onlyDominoFits(), [
      p(1, 'line5'),
      p(2, 'big_square'),
      null,
    ]);
    await h.launch(tester);
    await tapKey(tester, 'play');
    await tapKey(tester, 'continue-game');
    expect(find.byType(GameOverOverlay), findsOneWidget);
    expect(find.byKey(const ValueKey('rescue-shuffle')), findsOneWidget);
    expect(find.byKey(const ValueKey('rescue-bomb')), findsNothing); // none

    await tapKey(tester, 'rescue-shuffle');
    expect(find.byType(GameOverOverlay), findsNothing);
    expect(h.services.wallet.stock(PowerUp.shuffle), 0);
    // Saved again as an in-progress game.
    expect(h.services.games.loadActiveGame(GameMode.classic), isNotNull);
  });

  testWidgets('locked themes in Settings show a lock and price', (
    tester,
  ) async {
    final h = Harness();
    await h.launch(tester);
    await tapKey(tester, 'settings');
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('theme-neon')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byKey(const ValueKey('theme-lock-jewel')), findsNothing);
    for (final id in ['candy', 'wood', 'neon']) {
      expect(find.byKey(ValueKey('theme-lock-$id')), findsOneWidget);
    }
    expect(find.text('150'), findsOneWidget);
    expect(find.text('200'), findsOneWidget);
    expect(find.text('300'), findsOneWidget);
    await tapKey(tester, 'theme-neon');
    expect(find.byType(ShopScreen), findsOneWidget);
    expect(h.services.settings.value.blockThemeId, 'jewel');
  });
}
