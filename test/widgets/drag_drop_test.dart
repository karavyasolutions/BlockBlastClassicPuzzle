import 'package:flutter_test/flutter_test.dart';
import 'package:jewel_lines/app/theme/app_theme.dart';
import 'package:jewel_lines/features/gameplay/gameplay_screen.dart';
import 'package:jewel_lines/game/controllers/drag_controller.dart';
import 'package:jewel_lines/game/controllers/game_controller.dart';
import 'package:jewel_lines/game/models/board.dart';
import 'package:jewel_lines/game/models/grid_point.dart';
import 'package:jewel_lines/game/models/jewel_color.dart';
import 'package:jewel_lines/game/models/piece.dart';
import 'package:jewel_lines/game/models/piece_catalogue.dart';
import 'package:jewel_lines/game/rendering/board_painter.dart';
import 'package:jewel_lines/game/widgets/game_board.dart';
import 'package:jewel_lines/game/widgets/piece_tray.dart';
import 'package:jewel_lines/game/widgets/piece_view.dart';
import 'package:material_ui/material_ui.dart';

List<Piece?> fixedTray() => [
  Piece(id: 10, shape: PieceCatalogue.square, color: JewelColor.ruby),
  Piece(id: 11, shape: PieceCatalogue.tPiece, color: JewelColor.aqua),
  Piece(id: 12, shape: PieceCatalogue.line3, color: JewelColor.topaz),
];

Future<GameController> pumpGame(
  WidgetTester tester, {
  Size size = const Size(393, 852),
  Board? board,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  final game = GameController(board: board, tray: fixedTray());
  addTearDown(game.dispose);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: GameplayScreen(controller: game),
    ),
  );
  return game;
}

Rect gridRect(WidgetTester tester) {
  final paint = find
      .descendant(
        of: find.byType(GameBoard),
        matching: find.byType(CustomPaint),
      )
      .first;
  final r = tester.getRect(paint);
  return BoardPainter.gridRect(r.size).shift(r.topLeft);
}

Offset slotCenter(WidgetTester tester, int slot) {
  final tray = tester.getRect(find.byType(PieceTray));
  return Offset(tray.left + tray.width * (slot + 0.5) / 3, tray.center.dy);
}

/// Finger position that puts [piece]'s top-left on board cell (x, y).
Offset fingerFor(WidgetTester tester, Piece piece, int x, int y) {
  final grid = gridRect(tester);
  final cell = grid.width / 8;
  return Offset(
    grid.left + x * cell + piece.shape.width * cell / 2,
    grid.top + y * cell + piece.shape.height * cell + PieceLift.medium.offset,
  );
}

Future<void> drag(WidgetTester tester, Offset from, Offset to) async {
  final gesture = await tester.startGesture(from);
  await tester.pump();
  // Several steps, like a real finger.
  for (var i = 1; i <= 5; i++) {
    await gesture.moveTo(Offset.lerp(from, to, i / 5)!);
    await tester.pump();
  }
  await gesture.up();
  await tester.pumpAndSettle();
}

void main() {
  for (final size in const [Size(320, 568), Size(393, 852), Size(800, 1280)]) {
    testWidgets('drag a piece onto the board at $size', (tester) async {
      final game = await pumpGame(tester, size: size);
      final piece = game.tray[1]!; // T piece
      await drag(tester, slotCenter(tester, 1), fingerFor(tester, piece, 4, 5));

      expect(game.board.occupiedCount, 4);
      for (final p in const [
        GridPoint(4, 5),
        GridPoint(5, 5),
        GridPoint(6, 5),
        GridPoint(5, 6),
      ]) {
        expect(game.board.cellAt(p.x, p.y), JewelColor.aqua);
      }
      expect(game.tray[1], isNull);
      expect(find.byType(PieceView), findsNWidgets(2)); // remaining tray pieces
    });
  }

  testWidgets('while dragging, the piece floats above the finger and a ghost '
      'is shown; the tray slot is hidden', (tester) async {
    final game = await pumpGame(tester);
    final piece = game.tray[0]!;
    final target = fingerFor(tester, piece, 1, 1);
    final gesture = await tester.startGesture(slotCenter(tester, 0));
    await tester.pump();
    await gesture.moveTo(target);
    await tester.pump();

    // 3 tray PieceViews (one invisible) + 1 floating PieceView.
    expect(find.byType(PieceView), findsNWidgets(4));
    final floating = tester.getRect(find.byType(PieceView).last);
    expect(floating.bottom, closeTo(target.dy - PieceLift.medium.offset, 0.5));
    expect(floating.bottom, lessThan(target.dy)); // finger not covering it
    final grid = gridRect(tester);
    final cell = grid.width / 8;
    expect(floating.topLeft.dx, closeTo(grid.left + cell, 0.5));

    final opacity = tester.widget<Opacity>(
      find.ancestor(
        of: find.byType(PieceView).first,
        matching: find.byType(Opacity),
      ),
    );
    expect(opacity.opacity, 0);

    await gesture.up();
    await tester.pumpAndSettle();
    expect(game.board.occupiedCount, 4);
  });

  testWidgets('invalid drop on occupied cells returns the piece', (
    tester,
  ) async {
    final board = Board.empty().withCells({
      const GridPoint(2, 2): JewelColor.emerald,
    });
    final game = await pumpGame(tester, board: board);
    final piece = game.tray[0]!;
    await drag(tester, slotCenter(tester, 0), fingerFor(tester, piece, 1, 1));

    expect(game.board, same(board));
    expect(game.tray[0]?.id, piece.id);
    expect(find.byType(PieceView), findsNWidgets(3));
    // After the return animation the piece is visible again.
    final opacities = tester
        .widgetList<Opacity>(
          find.ancestor(
            of: find.byType(PieceView),
            matching: find.byType(Opacity),
          ),
        )
        .map((o) => o.opacity);
    expect(opacities, everyElement(1.0));
  });

  testWidgets('dropping outside the board returns the piece', (tester) async {
    final game = await pumpGame(tester);
    await drag(tester, slotCenter(tester, 2), slotCenter(tester, 0));
    expect(game.board.isEmpty, isTrue);
    expect(game.tray.whereType<Piece>(), hasLength(3));
  });

  testWidgets('a tap does not place a piece', (tester) async {
    final game = await pumpGame(tester);
    await tester.tapAt(slotCenter(tester, 0));
    await tester.pumpAndSettle();
    expect(game.board.isEmpty, isTrue);
    expect(game.tray[0]?.id, 10);
  });

  testWidgets('second finger cannot start another drag', (tester) async {
    final game = await pumpGame(tester);
    final first = await tester.startGesture(slotCenter(tester, 0), pointer: 1);
    await tester.pump();
    final second = await tester.startGesture(slotCenter(tester, 1), pointer: 2);
    await tester.pump();
    await second.moveTo(fingerFor(tester, game.tray[1]!, 0, 0));
    await second.up();
    await tester.pump();
    expect(game.board.isEmpty, isTrue);

    await first.moveTo(fingerFor(tester, game.tray[0]!, 5, 5));
    await first.up();
    await tester.pumpAndSettle();
    expect(game.board.occupiedCount, 4);
    expect(game.tray[1]?.id, 11);
  });

  testWidgets('placing all three pieces deals a new tray', (tester) async {
    final game = await pumpGame(tester);
    final targets = [
      const GridPoint(0, 0),
      const GridPoint(3, 0),
      const GridPoint(0, 4),
    ];
    for (var slot = 0; slot < 3; slot++) {
      final piece = game.tray[slot]!;
      await drag(
        tester,
        slotCenter(tester, slot),
        fingerFor(tester, piece, targets[slot].x, targets[slot].y),
      );
    }
    expect(game.board.occupiedCount, 4 + 4 + 3);
    expect(game.tray.whereType<Piece>(), hasLength(3));
    expect(find.byType(PieceView), findsNWidgets(3));
  });
}
