import 'package:flutter_test/flutter_test.dart';
import 'package:jewel_lines/app/app.dart';
import 'package:jewel_lines/app/app_services.dart';
import 'package:jewel_lines/core/ads/ad_service.dart';
import 'package:jewel_lines/core/ads/game_over_ad_counter.dart';
import 'package:jewel_lines/core/audio/sound_backend.dart';
import 'package:jewel_lines/data/local/key_value_store.dart';
import 'package:jewel_lines/data/models/game_snapshot.dart';
import 'package:jewel_lines/data/repositories/game_repository.dart';
import 'package:jewel_lines/features/game_over/game_over_overlay.dart';
import 'package:jewel_lines/features/home/home_screen.dart';
import 'package:jewel_lines/game/logic/scoring_service.dart';
import 'package:jewel_lines/game/models/board.dart';
import 'package:jewel_lines/game/models/game_mode.dart';
import 'package:jewel_lines/game/models/jewel_color.dart';
import 'package:jewel_lines/game/models/piece.dart';
import 'package:jewel_lines/game/models/piece_catalogue.dart';
import 'package:jewel_lines/game/rendering/board_painter.dart';
import 'package:jewel_lines/game/widgets/game_board.dart';
import 'package:jewel_lines/game/widgets/piece_tray.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/boards.dart';

Piece p(int id, String shape) =>
    Piece(id: id, shape: PieceCatalogue.byId(shape)!, color: JewelColor.ruby);

class Harness {
  Harness({int coins = 0})
    : store = InMemoryKeyValueStore()
        ..values['tutorial_seen'] = 1
        ..values['wallet.coins'] = coins
        ..values['wallet.welcome_given'] = 1;

  final InMemoryKeyValueStore store;
  final ads = FakeAdService(bannerHeight: 50);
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
          ads: ads,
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
  await tester.ensureVisible(find.byKey(ValueKey(key)));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(ValueKey(key)));
  await tester.pumpAndSettle();
}

Future<void> back(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Back'));
  await tester.pumpAndSettle();
}

final banner = find.byKey(const ValueKey('ad-banner'));

/// Drags tray [slot]'s piece so its top-left lands on board cell (x, y).
Future<void> drop(
  WidgetTester tester,
  int slot,
  Piece piece,
  int x,
  int y,
) async {
  final t = tester.getRect(find.byType(PieceTray));
  final start = Offset(t.left + t.width * (slot + 0.5) / 3, t.center.dy);
  final r = tester.getRect(
    find
        .descendant(
          of: find.byType(GameBoard),
          matching: find.byType(CustomPaint),
        )
        .first,
  );
  final g = BoardPainter.gridRect(r.size).shift(r.topLeft);
  final cell = g.width / 8;
  final target = Offset(
    g.left + x * cell + piece.shape.width * cell / 2,
    g.top + y * cell + piece.shape.height * cell + 96, // high lift (default)
  );
  final gesture = await tester.startGesture(start);
  await gesture.moveTo(Offset.lerp(start, target, 0.5)!);
  await gesture.moveTo(target);
  await gesture.up();
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('banner on every screen, including Home', (tester) async {
    final h = Harness();
    await h.saveGame(Board.empty(), [p(1, 'square'), null, null]);
    await h.launch(tester);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(banner, findsOneWidget, reason: 'home');

    for (final key in ['shop', 'settings']) {
      await tapKey(tester, key);
      expect(banner, findsOneWidget, reason: key);
      await back(tester);
      expect(banner, findsOneWidget, reason: 'home after $key');
    }

    await tester.tap(find.byTooltip('How to play'));
    await tester.pumpAndSettle();
    expect(banner, findsOneWidget, reason: 'how to play');
    await tester.binding.handlePopRoute(); // Android Back
    await tester.pumpAndSettle();
    expect(banner, findsOneWidget, reason: 'home after how to play');

    await tapKey(tester, 'play');
    await tapKey(tester, 'continue-game');
    expect(banner, findsOneWidget, reason: 'gameplay');
    // Pause overlay sits above the game; the banner stays below it.
    await tapKey(tester, 'pause-button');
    expect(banner, findsOneWidget, reason: 'paused');
  });

  // Earlier game overs since the last ad → ads shown after one more.
  for (final (earlier, ads, saved) in [(0, 0, 1), (3, 0, 4), (4, 1, 0)]) {
    testWidgets('game over number ${earlier + 1} shows $ads full-screen ads', (
      tester,
    ) async {
      final h = Harness();
      h.store.values['ads.game_overs_since_ad'] = earlier;
      // A domino at (0,0) clears nothing and leaves only isolated holes, so
      // the big square can't fit anywhere: game over.
      await h.saveGame(onlyDominoFits(), [
        p(1, 'domino'),
        p(2, 'big_square'),
        null,
      ]);
      await h.launch(tester);
      await tapKey(tester, 'play');
      await tapKey(tester, 'continue-game');

      expect(h.ads.interstitialsShown, 0);
      await drop(tester, 0, p(1, 'domino'), 0, 0);
      expect(find.byType(GameOverOverlay), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 1300));
      expect(h.ads.interstitialsShown, ads);
      expect(h.store.values['ads.game_overs_since_ad'], saved);

      // Play Again starts a fresh game without another ad.
      await tapKey(tester, 'play-again');
      expect(find.byType(GameOverOverlay), findsNothing);
      await tester.pump(const Duration(seconds: 2));
      expect(h.ads.interstitialsShown, ads);
    });
  }

  test('ad due on every 5th game over, also across restarts', () {
    final store = InMemoryKeyValueStore();
    final shownOn = <int>[];
    for (var i = 1; i <= 15; i++) {
      final counter = GameOverAdCounter(store)..recordGameOver(); // restart
      if (counter.takeDueAd()) shownOn.add(i);
    }
    expect(shownOn, [5, 10, 15]);
  });

  test('a skipped ad stays due for the next game over', () {
    final counter = GameOverAdCounter(InMemoryKeyValueStore());
    for (var i = 0; i < 6; i++) {
      counter.recordGameOver(); // left the 5th card before the ad
    }
    expect(counter.takeDueAd(), isTrue);
    expect(counter.takeDueAd(), isFalse);
  });

  testWidgets('no full-screen ad when a game is already over on resume', (
    tester,
  ) async {
    final h = Harness();
    h.store.values['ads.game_overs_since_ad'] = 5; // an ad is due
    await h.saveGame(onlyDominoFits(), [
      p(1, 'line5'),
      p(2, 'big_square'),
      null,
    ]);
    await h.launch(tester);
    await tapKey(tester, 'play');
    await tapKey(tester, 'continue-game');
    await tester.pump(const Duration(seconds: 2));
    expect(find.byType(GameOverOverlay), findsOneWidget);
    expect(h.ads.interstitialsShown, 0);
  });

  testWidgets('Game Over: watching an ad gives 10 coins', (tester) async {
    final h = Harness(coins: 5);
    await h.saveGame(onlyDominoFits(), [
      p(1, 'line5'),
      p(2, 'big_square'),
      null,
    ]);
    await h.launch(tester);
    await tapKey(tester, 'play');
    await tapKey(tester, 'continue-game');
    await tapKey(tester, 'watch-ad');
    expect(h.ads.rewardedShown, 1);
    expect(h.services.wallet.coins, 15);
    expect(find.text('+10 coins! Thanks for watching.'), findsOneWidget);

    // Closed early: no coins.
    h.ads.earnReward = false;
    await tapKey(tester, 'watch-ad');
    expect(h.services.wallet.coins, 15);
    expect(
      find.text('No coins this time: the ad was closed early.'),
      findsOneWidget,
    );
  });

  testWidgets('Shop: watch an ad for 10 coins; message when none ready', (
    tester,
  ) async {
    final h = Harness(coins: 140);
    await h.launch(tester);
    await tapKey(tester, 'shop');
    await tapKey(tester, 'shop-watch-ad');
    expect(h.services.wallet.coins, 150);
    expect(h.store.values['wallet.coins'], 150); // saved
    // Now Candy (150) is affordable.
    await tapKey(tester, 'shop-theme-candy');
    await tapKey(tester, 'confirm-buy');
    expect(h.services.wallet.ownsTheme('candy'), isTrue);

    h.ads.rewardedAvailable = false;
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, 2000));
    await tester.pumpAndSettle(); // back to the top of the list
    // No ad loaded: the button stays and explains instead of paying.
    final coins = h.services.wallet.coins;
    await tapKey(tester, 'shop-watch-ad');
    expect(find.textContaining('No ad available right now'), findsOneWidget);
    expect(h.services.wallet.coins, coins);
  });

  testWidgets('game over and not-enough popup explain a missing ad', (
    tester,
  ) async {
    final h = Harness(coins: 100);
    h.ads.rewardedAvailable = false;
    await h.saveGame(onlyDominoFits(), [
      p(1, 'line5'),
      p(2, 'big_square'),
      null,
    ]);
    await h.launch(tester);
    await tapKey(tester, 'shop');
    await tapKey(tester, 'shop-theme-candy');
    await tapKey(tester, 'not-enough-watch-ad');
    expect(find.textContaining('No ad available right now'), findsOneWidget);
    expect(h.services.wallet.coins, 100);
    await back(tester);
    await tester.pump(const Duration(seconds: 3)); // first message leaves
    await tester.pumpAndSettle();
    expect(find.textContaining('No ad available right now'), findsNothing);

    await tapKey(tester, 'play');
    await tapKey(tester, 'continue-game');
    await tapKey(tester, 'watch-ad');
    expect(find.textContaining('No ad available right now'), findsOneWidget);
    expect(h.services.wallet.coins, 100);
    expect(h.ads.rewardedShown, 0);
  });

  test('watchAdForCoins pays only when the reward is earned', () async {
    final ads = FakeAdService(earnReward: false);
    final services = AppServices.withStore(InMemoryKeyValueStore(), ads: ads);
    expect(await services.watchAdForCoins(), 0);
    expect(services.wallet.coins, 100); // welcome gift only
    ads.earnReward = true;
    expect(await services.watchAdForCoins(), 10);
    expect(services.wallet.coins, 110);
    ads.rewardedAvailable = false;
    expect(await services.watchAdForCoins(), 0);
    expect(services.wallet.coins, 110);
  });
}
