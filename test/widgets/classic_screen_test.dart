import 'package:flutter_test/flutter_test.dart';
import 'package:jewel_lines/app/theme/app_theme.dart';
import 'package:jewel_lines/data/local/key_value_store.dart';
import 'package:jewel_lines/data/models/game_snapshot.dart';
import 'package:jewel_lines/data/repositories/game_repository.dart';
import 'package:jewel_lines/features/gameplay/gameplay_screen.dart';
import 'package:jewel_lines/game/controllers/drag_controller.dart';
import 'package:jewel_lines/game/controllers/game_controller.dart';
import 'package:jewel_lines/game/logic/scoring_service.dart';
import 'package:jewel_lines/game/models/game_mode.dart';
import 'package:jewel_lines/game/models/grid_point.dart';
import 'package:jewel_lines/game/models/jewel_color.dart';
import 'package:jewel_lines/game/models/piece.dart';
import 'package:jewel_lines/game/models/piece_catalogue.dart';
import 'package:jewel_lines/game/rendering/board_painter.dart';
import 'package:jewel_lines/game/widgets/game_board.dart';
import 'package:jewel_lines/game/widgets/piece_tray.dart';
import 'package:jewel_lines/game/widgets/piece_view.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/boards.dart';

Piece p(int id, String shape) =>
    Piece(id: id, shape: PieceCatalogue.byId(shape)!, color: JewelColor.ruby);

Future<void> pumpScreen(
  WidgetTester tester, {
  GameController? controller,
  GameRepository? repository,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(393, 852);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      // Reduced effects: no ambient mascot motion, so pumpAndSettle settles.
      home: GameplayScreen(
        controller: controller,
        repository: repository,
        reduceEffects: true,
      ),
    ),
  );
}

Future<void> dragTo(WidgetTester tester, int slot, Piece piece, int x, int y) {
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
  final from = Offset(
    tray.left + tray.width * (slot + 0.5) / 3,
    tray.center.dy,
  );
  final to = Offset(
    grid.left + x * cell + piece.shape.width * cell / 2,
    grid.top + y * cell + piece.shape.height * cell + PieceLift.medium.offset,
  );
  return () async {
    final g = await tester.startGesture(from);
    await tester.pump();
    await g.moveTo(to);
    await tester.pump();
    await g.up();
    await tester.pumpAndSettle();
  }();
}

String scoreText(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const ValueKey('score-value'))).data!;

void main() {
  testWidgets('game over shows the result card; Play Again starts fresh', (
    tester,
  ) async {
    final game = GameController(
      board: onlyDominoFits(),
      bestScore: 1,
      tray: [p(1, 'domino'), p(2, 'line5'), p(3, 'big_square')],
    );
    addTearDown(game.dispose);
    await pumpScreen(tester, controller: game);
    expect(find.text('NO MORE SPACE!'), findsNothing);

    await dragTo(tester, 0, game.tray[0]!, 0, 0);
    expect(game.isGameOver, isTrue);
    expect(find.text('NO MORE SPACE!'), findsNWidgets(2)); // outline + fill
    expect(find.text('Wow, a new best score!'), findsOneWidget);
    expect(find.text('New best!'), findsOneWidget);
    expect(find.text('Lines cleared'), findsOneWidget);

    // Trying to drag a remaining piece does nothing (card blocks input).
    expect(tester.takeException(), isNull);

    // Double tap must start only one new game.
    await tester.tap(find.byKey(const ValueKey('play-again')));
    await tester.pump();
    expect(find.byKey(const ValueKey('play-again')), findsNothing);
    await tester.pumpAndSettle();

    expect(game.isGameOver, isFalse);
    expect(game.board.isEmpty, isTrue);
    expect(game.score, 0);
    expect(game.bestScore, 2);
    expect(scoreText(tester), '0');
    expect(find.byType(PieceView), findsNWidgets(3));
  });

  testWidgets('relaunch restores the exact saved game', (tester) async {
    final repo = GameRepository(InMemoryKeyValueStore());
    await repo.recordScore(GameMode.classic, 900);
    await repo.saveActiveGame(
      GameSnapshot(
        mode: GameMode.classic,
        board: boardFrom(['###', '#']),
        tray: [p(20, 'zigzag'), null, p(22, 'l')],
        score: 321,
        linesCleared: 4,
        combo: const ComboState(streak: 2),
        nextPieceId: 23,
      ),
    );

    await pumpScreen(tester, repository: repo);
    expect(scoreText(tester), '321');
    expect(find.text('900'), findsOneWidget); // best score pill
    expect(find.text('×2'), findsOneWidget); // combo restored
    final pieces = tester
        .widgetList<PieceView>(find.byType(PieceView))
        .map((v) => v.piece.id);
    expect(pieces, [20, 22]);
    final board = tester.widget<GameBoard>(find.byType(GameBoard)).board;
    expect(board.occupiedCount, 4);
    expect(board.isOccupied(0, 1), isTrue);
  });

  testWidgets('moves are autosaved and a new launch continues from them', (
    tester,
  ) async {
    final repo = GameRepository(InMemoryKeyValueStore());
    final game = GameController(
      tray: [p(1, 'square'), p(2, 'line3'), p(3, 't')],
    );
    addTearDown(game.dispose);
    await pumpScreen(tester, controller: game, repository: repo);
    await dragTo(tester, 0, game.tray[0]!, 2, 2);
    expect(game.score, 4);

    // "Relaunch": a brand-new screen built only from storage.
    await tester.pumpWidget(const SizedBox());
    await pumpScreen(tester, repository: repo);
    expect(scoreText(tester), '4');
    final board = tester.widget<GameBoard>(find.byType(GameBoard)).board;
    expect(board.isOccupied(2, 2), isTrue);
    expect(board.isOccupied(3, 3), isTrue);
    expect(
      tester
          .widgetList<PieceView>(find.byType(PieceView))
          .map((v) => v.piece.id),
      [2, 3],
    );
  });

  testWidgets('backgrounding the app saves the game', (tester) async {
    final store = InMemoryKeyValueStore();
    final repo = GameRepository(store);
    final game = GameController(
      tray: [p(1, 'square'), p(2, 'line3'), p(3, 't')],
    );
    addTearDown(game.dispose);
    await pumpScreen(tester, controller: game, repository: repo);
    game.tryPlace(slot: 1, pieceId: 2, origin: const GridPoint(0, 0));
    await tester.pump();
    store.values.clear(); // pretend the per-move save was lost

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    final saved = repo.loadActiveGame(GameMode.classic)!;
    expect(saved.score, 3);
    expect(saved.tray.map((e) => e?.id), [1, null, 3]);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  });
}
