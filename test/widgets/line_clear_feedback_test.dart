import 'package:flutter_test/flutter_test.dart';
import 'package:jewel_lines/app/theme/app_theme.dart';
import 'package:jewel_lines/features/gameplay/gameplay_screen.dart';
import 'package:jewel_lines/game/controllers/drag_controller.dart';
import 'package:jewel_lines/game/controllers/game_controller.dart';
import 'package:jewel_lines/game/logic/turn_resolver.dart';
import 'package:jewel_lines/game/models/board.dart';
import 'package:jewel_lines/game/models/grid_point.dart';
import 'package:jewel_lines/game/models/jewel_color.dart';
import 'package:jewel_lines/game/models/piece.dart';
import 'package:jewel_lines/game/models/piece_catalogue.dart';
import 'package:jewel_lines/game/rendering/board_painter.dart';
import 'package:jewel_lines/game/rendering/effects_painter.dart';
import 'package:jewel_lines/game/widgets/game_board.dart';
import 'package:jewel_lines/game/widgets/piece_tray.dart';
import 'package:material_ui/material_ui.dart';

/// Row 7 filled except (0,7),(1,7); row 6 filled except (0,6),(1,6).
Board almostTwoRows() => Board.empty().withCells({
  for (var x = 2; x < 8; x++) ...{
    GridPoint(x, 7): JewelColor.amber,
    GridPoint(x, 6): JewelColor.emerald,
  },
});

List<Piece?> tray() => [
  Piece(id: 1, shape: PieceCatalogue.domino, color: JewelColor.ruby),
  Piece(id: 2, shape: PieceCatalogue.square, color: JewelColor.aqua),
  Piece(id: 3, shape: PieceCatalogue.line3, color: JewelColor.topaz),
];

void main() {
  group('GameController scoring', () {
    test(
      'accumulates score, lines and best; emits outcomes after update',
      () async {
        final game = GameController(
          board: almostTwoRows(),
          tray: tray(),
          bestScore: 10,
        );
        final events = <PlacementOutcome>[];
        int? scoreSeenByListener;
        game.placements.listen((o) {
          events.add(o);
          scoreSeenByListener = game.score;
        });

        // Domino completes row 7 only: 2 + 10.
        expect(
          game.tryPlace(slot: 0, pieceId: 1, origin: const GridPoint(0, 7)),
          isTrue,
        );
        expect(game.score, 12);
        expect(game.linesCleared, 1);
        expect(game.combo.streak, 1);
        expect(game.bestScore, 12);
        expect(game.isNewBest, isTrue);
        expect(events.single.lines.rows, [7]);
        expect(scoreSeenByListener, 12);

        // Line of 3 elsewhere: a miss, combo kept.
        game.tryPlace(slot: 2, pieceId: 3, origin: const GridPoint(0, 0));
        expect(game.score, 15);
        expect(game.combo.misses, 1);

        // Square at (0,5) completes row 6 → ×2 combo: 4 + 10×2.
        game.tryPlace(slot: 1, pieceId: 2, origin: const GridPoint(0, 5));
        expect(game.score, 15 + 4 + 20);
        expect(game.linesCleared, 2);
        expect(events, hasLength(3));
        game.dispose();
      },
    );

    test('best score is not lowered and isNewBest needs to beat it', () {
      final game = GameController(tray: tray(), bestScore: 500);
      game.tryPlace(slot: 0, pieceId: 1, origin: const GridPoint(0, 0));
      expect(game.bestScore, 500);
      expect(game.isNewBest, isFalse);
      game.dispose();
    });
  });

  Future<GameController> pump(
    WidgetTester tester, {
    bool reduceEffects = false,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.reset);
    final game = GameController(board: almostTwoRows(), tray: tray());
    addTearDown(game.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: GameplayScreen(controller: game, reduceEffects: reduceEffects),
      ),
    );
    return game;
  }

  Rect grid(WidgetTester tester) {
    final r = tester.getRect(
      find
          .descendant(
            of: find.byType(GameBoard),
            matching: find.byType(CustomPaint),
          )
          .first,
    );
    return BoardPainter.gridRect(r.size).shift(r.topLeft);
  }

  Offset finger(WidgetTester tester, Piece piece, int x, int y) {
    final g = grid(tester);
    final cell = g.width / 8;
    return Offset(
      g.left + x * cell + piece.shape.width * cell / 2,
      g.top + y * cell + piece.shape.height * cell + PieceLift.medium.offset,
    );
  }

  Offset slot(WidgetTester tester, int i) {
    final t = tester.getRect(find.byType(PieceTray));
    return Offset(t.left + t.width * (i + 0.5) / 3, t.center.dy);
  }

  Finder effectPaint() => find.byWidgetPredicate(
    (w) => w is CustomPaint && w.painter is ClearEffectPainter,
  );

  for (final reduce in [false, true]) {
    testWidgets('clearing a line plays feedback and updates the score '
        '(reduceEffects: $reduce)', (tester) async {
      final game = await pump(tester, reduceEffects: reduce);
      expect(find.text('LINE READY!'), findsOneWidget);
      double cueOpacity() => tester
          .widget<AnimatedOpacity>(
            find.ancestor(
              of: find.text('LINE READY!'),
              matching: find.byType(AnimatedOpacity),
            ),
          )
          .opacity;
      expect(cueOpacity(), 0);

      final piece = game.tray[0]!;
      final g = await tester.startGesture(slot(tester, 0));
      await tester.pump();
      await g.moveTo(finger(tester, piece, 0, 7));
      await tester.pump();
      expect(cueOpacity(), 1); // drop would complete row 7

      await g.up();
      await tester.pump();
      expect(game.score, 12);
      expect(game.board.occupiedCount, 6); // row 6 remains
      expect(effectPaint(), findsOneWidget);
      expect(find.text('Nice!'), findsNWidgets(2)); // outline + fill
      expect(find.text('+10'), findsWidgets);
      expect(cueOpacity(), 0);

      await tester.pumpAndSettle();
      expect(effectPaint(), findsNothing); // effect removed when finished
      expect(find.text('Nice!'), findsNothing);
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('score-value'))).data,
        '12',
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('combo appears in the header and the floating text', (
    tester,
  ) async {
    final game = await pump(tester);
    // Clear row 7 (×1) then row 6 (×2) via drags.
    final domino = game.tray[0]!;
    var g = await tester.startGesture(slot(tester, 0));
    await tester.pump();
    await g.moveTo(finger(tester, domino, 0, 7));
    await g.up();
    await tester.pumpAndSettle();

    final square = game.tray[1]!;
    g = await tester.startGesture(slot(tester, 1));
    await tester.pump();
    await g.moveTo(finger(tester, square, 0, 5));
    await g.up();
    await tester.pump();
    expect(game.combo.multiplier, 2);
    expect(find.text('Combo ×2'), findsOneWidget);
    expect(find.text('×2'), findsOneWidget); // header pill
    expect(find.text('+20'), findsWidgets);
    await tester.pumpAndSettle();
    expect(game.score, 12 + 4 + 20);
  });

  testWidgets('a drop without clears plays no clear effect', (tester) async {
    final game = await pump(tester);
    final piece = game.tray[2]!;
    final g = await tester.startGesture(slot(tester, 2));
    await tester.pump();
    await g.moveTo(finger(tester, piece, 0, 0));
    await g.up();
    await tester.pump();
    expect(game.score, 3);
    expect(effectPaint(), findsNothing);
    await tester.pumpAndSettle();
  });
}
