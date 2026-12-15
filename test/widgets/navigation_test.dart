import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jewel_lines/app/app.dart';
import 'package:jewel_lines/app/app_services.dart';
import 'package:jewel_lines/data/local/key_value_store.dart';
import 'package:jewel_lines/data/models/game_snapshot.dart';
import 'package:jewel_lines/data/repositories/game_repository.dart';
import 'package:jewel_lines/features/gameplay/gameplay_screen.dart';
import 'package:jewel_lines/features/home/home_screen.dart';
import 'package:jewel_lines/features/how_to_play/how_to_play_screen.dart';
import 'package:jewel_lines/features/mode_select/mode_select_screen.dart';
import 'package:jewel_lines/features/pause/pause_overlay.dart';
import 'package:jewel_lines/features/splash/splash_screen.dart';
import 'package:jewel_lines/game/controllers/drag_controller.dart';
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

InMemoryKeyValueStore returningPlayer() =>
    InMemoryKeyValueStore()..values['tutorial_seen'] = 1;

Future<void> saveGame(
  InMemoryKeyValueStore store, {
  required int score,
  Board? board,
  List<Piece?>? tray,
}) => GameRepository(store).saveActiveGame(
  GameSnapshot(
    mode: GameMode.classic,
    board: board ?? Board.empty(),
    tray: tray ?? [p(1, 'square'), p(2, 'line3'), p(3, 't')],
    score: score,
    linesCleared: 0,
    combo: ComboState.none,
    nextPieceId: 4,
  ),
);

/// Launches the real app with in-memory storage and calm visuals, and
/// waits until the splash has moved on.
Future<void> launch(
  WidgetTester tester,
  InMemoryKeyValueStore store, {
  Duration splash = Duration.zero,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(393, 852);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    BlockBlastApp(
      loadServices: () async =>
          AppServices.withStore(store, reduceEffects: true),
      splashMinDuration: splash,
    ),
  );
  if (splash == Duration.zero) {
    await tester.pump();
    await tester.pump();
    await tester.pumpAndSettle();
  }
}

Future<void> tapKey(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(ValueKey(key)));
  await tester.pumpAndSettle();
}

Future<void> systemBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

String scoreText(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const ValueKey('score-value'))).data!;

Future<void> dragTo(
  WidgetTester tester,
  int slot,
  Piece piece,
  int x,
  int y,
) async {
  final r = tester.getRect(
    find
        .descendant(
          of: find.byType(GameBoard),
          matching: find.byType(CustomPaint),
        )
        .first,
  );
  final grid = BoardPainter.gridRect(r.size).shift(r.topLeft);
  final cell = grid.width / 8;
  final tray = tester.getRect(find.byType(PieceTray));
  final g = await tester.startGesture(
    Offset(tray.left + tray.width * (slot + 0.5) / 3, tray.center.dy),
  );
  await tester.pump();
  await g.moveTo(
    Offset(
      grid.left + x * cell + piece.shape.width * cell / 2,
      grid.top + y * cell + piece.shape.height * cell + PieceLift.medium.offset,
    ),
  );
  await tester.pump();
  await g.up();
  await tester.pumpAndSettle();
}

void main() {
  group('Splash', () {
    testWidgets('stays for the minimum time, then opens Home', (tester) async {
      await launch(
        tester,
        returningPlayer(),
        splash: const Duration(milliseconds: 1200),
      );
      await tester.pump(const Duration(milliseconds: 1000));
      expect(find.byType(SplashScreen), findsOneWidget);
      expect(find.byType(HomeScreen), findsNothing);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.byType(SplashScreen), findsNothing);
      expect(find.byType(HomeScreen), findsOneWidget);
    });
  });

  group('First launch tutorial', () {
    testWidgets('shown once; Got it! starts a game with Home underneath', (
      tester,
    ) async {
      final store = InMemoryKeyValueStore();
      await launch(tester, store);
      expect(find.byType(HowToPlayScreen), findsOneWidget);
      expect(find.text('Drag a piece onto the grid'), findsOneWidget);

      await tapKey(tester, 'tutorial-next');
      expect(find.text('Fill a line to clear it'), findsOneWidget);
      await tapKey(tester, 'tutorial-next');
      expect(find.text('Game over when nothing fits'), findsOneWidget);
      expect(find.text('GOT IT!'), findsOneWidget);
      await tapKey(tester, 'tutorial-next');

      expect(find.byType(GameplayScreen), findsOneWidget);
      expect(store.values['tutorial_seen'], 1);
      // Leaving the game lands on Home.
      await systemBack(tester); // → Pause
      await tapKey(tester, 'home');
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('Back on the first-launch tutorial skips to Home', (
      tester,
    ) async {
      final store = InMemoryKeyValueStore();
      await launch(tester, store);
      await systemBack(tester);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(store.values['tutorial_seen'], 1);
    });

    testWidgets('returning players go straight to Home; tutorial reopens', (
      tester,
    ) async {
      await launch(tester, returningPlayer());
      expect(find.byType(HomeScreen), findsOneWidget);
      await tester.tap(find.byTooltip('How to play'));
      await tester.pumpAndSettle();
      expect(find.byType(HowToPlayScreen), findsOneWidget);
      await tapKey(tester, 'tutorial-next');
      await tapKey(tester, 'tutorial-next');
      await tapKey(tester, 'tutorial-next'); // Got it! → back
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(GameplayScreen), findsNothing);
    });
  });

  group('Home', () {
    testWidgets('shows best score; PLAY starts Classic without a dialog '
        'when nothing is in progress', (tester) async {
      final store = returningPlayer();
      await GameRepository(store).recordScore(GameMode.classic, 777);
      await launch(tester, store);
      expect(find.text('777'), findsOneWidget);
      expect(find.text('PLAY'), findsOneWidget);
      await tapKey(tester, 'play');
      expect(find.byType(GameplayScreen), findsOneWidget);
      expect(scoreText(tester), '0');
    });

    testWidgets('Continue restores the saved game', (tester) async {
      final store = returningPlayer();
      await saveGame(store, score: 120);
      await launch(tester, store);
      expect(find.text('CONTINUE'), findsOneWidget);
      await tapKey(tester, 'play');
      expect(find.text('Welcome back!'), findsOneWidget);
      await tapKey(tester, 'continue-game');
      expect(scoreText(tester), '120');
    });

    testWidgets('New Game discards the saved game', (tester) async {
      final store = returningPlayer();
      await saveGame(store, score: 120);
      await launch(tester, store);
      await tapKey(tester, 'play');
      await tapKey(tester, 'new-game');
      expect(scoreText(tester), '0');
      expect(GameRepository(store).loadActiveGame(GameMode.classic)!.score, 0);
    });

    testWidgets('dismissing the Continue dialog stays on Home', (tester) async {
      final store = returningPlayer();
      await saveGame(store, score: 50);
      await launch(tester, store);
      await tapKey(tester, 'play');
      await systemBack(tester);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(GameplayScreen), findsNothing);
    });

    testWidgets('Adventure is shown but not playable yet', (tester) async {
      await launch(tester, returningPlayer());
      expect(find.text('Coming soon'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('adventure')));
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('Back needs a second press to exit', (tester) async {
      final calls = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          calls.add(call.method);
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await launch(tester, returningPlayer());
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.text('Press back again to exit'), findsOneWidget);
      expect(calls, isNot(contains('SystemNavigator.pop')));
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(calls.where((c) => c == 'SystemNavigator.pop'), hasLength(1));
      await tester.pumpAndSettle();
    });
  });

  group('Mode Select', () {
    testWidgets('Classic plays; other modes are coming soon', (tester) async {
      await launch(tester, returningPlayer());
      await tapKey(tester, 'modes');
      expect(find.byType(ModeSelectScreen), findsOneWidget);
      expect(find.text('Coming soon'), findsNWidgets(3));
      expect(find.text('Best: 0'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('mode-daily')));
      await tester.pumpAndSettle();
      expect(find.byType(GameplayScreen), findsNothing);

      await tapKey(tester, 'mode-classic');
      expect(find.byType(GameplayScreen), findsOneWidget);
      await systemBack(tester); // Pause
      await tapKey(tester, 'home'); // back to Mode Select
      expect(find.byType(ModeSelectScreen), findsOneWidget);
      await systemBack(tester);
      expect(find.byType(HomeScreen), findsOneWidget);
    });
  });

  group('Pause', () {
    Future<void> startSavedGame(WidgetTester tester, int score) async {
      final store = returningPlayer();
      await saveGame(store, score: score);
      await launch(tester, store);
      await tapKey(tester, 'play');
      await tapKey(tester, 'continue-game');
    }

    testWidgets('pause button and Resume keep the exact game', (tester) async {
      await startSavedGame(tester, 40);
      final boardBefore = tester
          .widget<GameBoard>(find.byType(GameBoard))
          .board;
      await tapKey(tester, 'pause-button');
      expect(find.byType(PauseOverlay), findsOneWidget);
      expect(find.text('PAUSED'), findsNWidgets(2));
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('pause-score'))).data,
        '40',
      );
      await tapKey(tester, 'resume');
      expect(find.byType(PauseOverlay), findsNothing);
      expect(scoreText(tester), '40');
      expect(
        tester.widget<GameBoard>(find.byType(GameBoard)).board,
        same(boardBefore),
      );
    });

    testWidgets('Android Back opens Pause, and again resumes', (tester) async {
      await startSavedGame(tester, 40);
      await systemBack(tester);
      expect(find.byType(PauseOverlay), findsOneWidget);
      await systemBack(tester);
      expect(find.byType(PauseOverlay), findsNothing);
      expect(find.byType(GameplayScreen), findsOneWidget);
    });

    testWidgets('losing focus auto-pauses', (tester) async {
      await startSavedGame(tester, 40);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expect(find.byType(PauseOverlay), findsOneWidget);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(find.byType(PauseOverlay), findsOneWidget); // player resumes
    });

    testWidgets('Restart at a low score needs no confirmation', (tester) async {
      await startSavedGame(tester, 40);
      await tapKey(tester, 'pause-button');
      await tapKey(tester, 'restart');
      expect(find.byType(PauseOverlay), findsNothing);
      expect(scoreText(tester), '0');
    });

    testWidgets('Restart above 500 asks first', (tester) async {
      await startSavedGame(tester, 650);
      await tapKey(tester, 'pause-button');
      await tapKey(tester, 'restart');
      expect(find.text('Start over?'), findsOneWidget);
      await tapKey(tester, 'keep-playing');
      expect(find.byType(PauseOverlay), findsOneWidget);
      expect(scoreText(tester), '650');

      await tapKey(tester, 'restart');
      await tapKey(tester, 'confirm-restart');
      expect(find.byType(PauseOverlay), findsNothing);
      expect(scoreText(tester), '0');
    });

    testWidgets('Home saves and returns; Continue resumes it', (tester) async {
      await startSavedGame(tester, 40);
      await tapKey(tester, 'pause-button');
      await tapKey(tester, 'home');
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.text('CONTINUE'), findsOneWidget);
      await tapKey(tester, 'play');
      await tapKey(tester, 'continue-game');
      expect(scoreText(tester), '40');
    });
  });

  testWidgets('Game Over → Home updates the best score; → Play Again', (
    tester,
  ) async {
    final store = returningPlayer();
    await saveGame(
      store,
      score: 10,
      board: onlyDominoFits(),
      tray: [p(1, 'domino'), p(2, 'line5'), p(3, 'big_square')],
    );
    await launch(tester, store);
    await tapKey(tester, 'play');
    await tapKey(tester, 'continue-game');
    await dragTo(tester, 0, p(1, 'domino'), 0, 0);
    expect(find.text('NO MORE SPACE!'), findsNWidgets(2));

    // Back after game over goes Home.
    await systemBack(tester);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('12'), findsOneWidget); // best = 10 + 2
    expect(find.text('PLAY'), findsOneWidget); // finished game not resumable
  });
}
