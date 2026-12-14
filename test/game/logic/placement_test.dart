import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:jewel_lines/game/logic/drop_targeting.dart';
import 'package:jewel_lines/game/logic/line_clear_service.dart';
import 'package:jewel_lines/game/logic/placement_validator.dart';
import 'package:jewel_lines/game/models/board.dart';
import 'package:jewel_lines/game/models/grid_point.dart';
import 'package:jewel_lines/game/models/jewel_color.dart';
import 'package:jewel_lines/game/models/piece.dart';
import 'package:jewel_lines/game/models/piece_catalogue.dart';

Board fillRow(Board b, int y, {List<int> except = const []}) => b.withCells({
  for (var x = 0; x < b.width; x++)
    if (!except.contains(x)) GridPoint(x, y): JewelColor.amber,
});

void main() {
  final empty = Board.empty();

  group('PlacementValidator', () {
    test('every shape fits at every corner of an empty board', () {
      for (final shape in PieceCatalogue.all) {
        final corners = [
          const GridPoint(0, 0),
          GridPoint(8 - shape.width, 0),
          GridPoint(0, 8 - shape.height),
          GridPoint(8 - shape.width, 8 - shape.height),
        ];
        for (final c in corners) {
          expect(
            PlacementValidator.canPlace(empty, shape, c),
            isTrue,
            reason: '${shape.id} at $c',
          );
        }
      }
    });

    test('rejects out-of-bounds placements on every edge', () {
      final line5 = PieceCatalogue.line5;
      expect(
        PlacementValidator.canPlace(empty, line5, const GridPoint(4, 0)),
        isFalse,
      );
      expect(
        PlacementValidator.canPlace(empty, line5, const GridPoint(-1, 0)),
        isFalse,
      );
      expect(
        PlacementValidator.canPlace(empty, line5, const GridPoint(0, -1)),
        isFalse,
      );
      expect(
        PlacementValidator.canPlace(empty, line5, const GridPoint(0, 8)),
        isFalse,
      );
      expect(
        PlacementValidator.canPlace(empty, line5, const GridPoint(3, 7)),
        isTrue,
      );
    });

    test('rejects overlap with occupied cells, allows holes in shape', () {
      final board = empty.withCells({const GridPoint(1, 1): JewelColor.ruby});
      // T covers (0,0)(1,0)(2,0)(1,1): blocked at origin (0,0).
      expect(
        PlacementValidator.canPlace(
          board,
          PieceCatalogue.tPiece,
          const GridPoint(0, 0),
        ),
        isFalse,
      );
      // Corner covers (0,0)(1,0)(0,1); its empty (1,1) is the occupied cell.
      expect(
        PlacementValidator.canPlace(
          board,
          PieceCatalogue.corner,
          const GridPoint(0, 0),
        ),
        isTrue,
      );
    });

    test('place writes all cells atomically with the piece colour', () {
      final piece = Piece(
        id: 1,
        shape: PieceCatalogue.lPiece,
        color: JewelColor.emerald,
      );
      final after = PlacementValidator.place(
        empty,
        piece,
        const GridPoint(3, 2),
      );
      expect(after.occupiedCount, 4);
      for (final p in const [
        GridPoint(3, 2),
        GridPoint(3, 3),
        GridPoint(3, 4),
        GridPoint(4, 4),
      ]) {
        expect(after.cellAt(p.x, p.y), JewelColor.emerald);
      }
      expect(empty.isEmpty, isTrue);
    });

    test('place throws and changes nothing for an illegal move', () {
      final board = empty.withCells({const GridPoint(2, 0): JewelColor.ruby});
      final piece = Piece(
        id: 1,
        shape: PieceCatalogue.line3,
        color: JewelColor.aqua,
      );
      expect(
        () => PlacementValidator.place(board, piece, const GridPoint(0, 0)),
        throwsStateError,
      );
      expect(board.occupiedCount, 1);
    });

    test('fitsAnywhere detects when a shape has no room', () {
      var board = empty;
      for (var y = 0; y < 8; y++) {
        board = fillRow(board, y, except: [y % 8]); // diagonal holes only
      }
      expect(
        PlacementValidator.fitsAnywhere(board, PieceCatalogue.domino),
        isFalse,
      );
      expect(
        PlacementValidator.fitsAnywhere(empty, PieceCatalogue.bigSquare),
        isTrue,
      );
    });
  });

  group('LineClearService.findCompleted', () {
    test('no lines on an empty board', () {
      expect(LineClearService.findCompleted(empty).isEmpty, isTrue);
    });

    test('detects a row, a column, and counts crossing cells once', () {
      var board = fillRow(empty, 3);
      board = board.withCells({
        for (var y = 0; y < 8; y++) GridPoint(5, y): JewelColor.topaz,
      });
      final lines = LineClearService.findCompleted(board);
      expect(lines.rows, [3]);
      expect(lines.columns, [5]);
      expect(lines.count, 2);
      expect(lines.cells(board), hasLength(15)); // 8 + 8 - 1 intersection
    });

    test('a nearly-full row is not complete', () {
      final board = fillRow(empty, 0, except: [7]);
      expect(LineClearService.findCompleted(board).isEmpty, isTrue);
    });
  });

  group('DropTargeting', () {
    const grid = Rect.fromLTWH(100, 200, 320, 320); // 40 px cells

    test('snaps the piece top-left to the nearest cell', () {
      GridPoint snap(double x, double y) => DropTargeting.snapOrigin(
        pieceTopLeft: Offset(x, y),
        gridRect: grid,
        board: empty,
      );
      expect(snap(100, 200), const GridPoint(0, 0));
      expect(snap(119, 219), const GridPoint(0, 0));
      expect(snap(121, 221), const GridPoint(1, 1));
      expect(snap(380, 480), const GridPoint(7, 7));
      expect(snap(85, 200), const GridPoint(0, 0)); // within half a cell
      expect(snap(70, 200), const GridPoint(-1, 0));
    });

    test('valid preview over an empty area', () {
      final piece = Piece(
        id: 1,
        shape: PieceCatalogue.square,
        color: JewelColor.ruby,
      );
      final p = DropTargeting.preview(
        board: empty,
        piece: piece,
        pieceTopLeft: const Offset(140, 240),
        gridRect: grid,
      )!;
      expect(p.origin, const GridPoint(1, 1));
      expect(p.isValid, isTrue);
      expect(p.lineCells, isEmpty);
    });

    test('invalid preview over an occupied cell', () {
      final board = empty.withCells({const GridPoint(2, 2): JewelColor.aqua});
      final piece = Piece(
        id: 1,
        shape: PieceCatalogue.square,
        color: JewelColor.ruby,
      );
      final p = DropTargeting.preview(
        board: board,
        piece: piece,
        pieceTopLeft: const Offset(140, 240),
        gridRect: grid,
      )!;
      expect(p.isValid, isFalse);
      expect(p.lineCells, isEmpty);
    });

    test('no preview when the piece would hang off the board', () {
      final piece = Piece(
        id: 1,
        shape: PieceCatalogue.line5,
        color: JewelColor.ruby,
      );
      expect(
        DropTargeting.preview(
          board: empty,
          piece: piece,
          pieceTopLeft: const Offset(260, 200),
          gridRect: grid,
        ),
        isNull,
      );
      expect(
        DropTargeting.preview(
          board: empty,
          piece: piece,
          pieceTopLeft: const Offset(100, 600),
          gridRect: grid,
        ),
        isNull,
      );
    });

    test('preview reports cells of lines the drop would complete', () {
      final board = fillRow(empty, 7, except: [6, 7]);
      final piece = Piece(
        id: 1,
        shape: PieceCatalogue.domino,
        color: JewelColor.ruby,
      );
      final p = DropTargeting.preview(
        board: board,
        piece: piece,
        pieceTopLeft: const Offset(340, 480),
        gridRect: grid,
      )!;
      expect(p.origin, const GridPoint(6, 7));
      expect(p.isValid, isTrue);
      expect(p.lineCells, {for (var x = 0; x < 8; x++) GridPoint(x, 7)});
    });
  });
}
