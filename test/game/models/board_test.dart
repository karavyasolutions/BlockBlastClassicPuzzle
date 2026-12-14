import 'package:flutter_test/flutter_test.dart';
import 'package:jewel_lines/game/models/board.dart';
import 'package:jewel_lines/game/models/grid_point.dart';
import 'package:jewel_lines/game/models/jewel_color.dart';

void main() {
  group('Board', () {
    test('standard board is an empty 8×8 grid', () {
      final board = Board.empty();
      expect(board.width, 8);
      expect(board.height, 8);
      expect(board.cellCount, 64);
      expect(board.isEmpty, isTrue);
      expect(board.occupancy, 0);
      for (var y = 0; y < 8; y++) {
        for (var x = 0; x < 8; x++) {
          expect(board.cellAt(x, y), isNull);
        }
      }
    });

    test('inBounds covers corners and rejects outside cells', () {
      final board = Board.empty();
      expect(board.inBounds(0, 0), isTrue);
      expect(board.inBounds(7, 7), isTrue);
      expect(board.inBounds(-1, 0), isFalse);
      expect(board.inBounds(0, 8), isFalse);
      expect(board.inBounds(8, 0), isFalse);
      expect(() => board.cellAt(8, 0), throwsRangeError);
    });

    test('withCells returns a new board and leaves the original intact', () {
      final empty = Board.empty();
      final filled = empty.withCells({
        const GridPoint(0, 0): JewelColor.ruby,
        const GridPoint(7, 7): JewelColor.aqua,
        const GridPoint(3, 5): JewelColor.topaz,
      });
      expect(empty.isEmpty, isTrue);
      expect(filled.occupiedCount, 3);
      expect(filled.cellAt(0, 0), JewelColor.ruby);
      expect(filled.cellAt(7, 7), JewelColor.aqua);
      expect(filled.cellAt(3, 5), JewelColor.topaz);
      expect(filled.isOccupied(5, 3), isFalse);
      expect(filled.occupancy, closeTo(3 / 64, 1e-9));

      final cleared = filled.withCells({const GridPoint(0, 0): null});
      expect(cleared.occupiedCount, 2);
      expect(cleared.cellAt(0, 0), isNull);
    });

    test('withCells rejects out-of-bounds writes', () {
      expect(
        () => Board.empty().withCells({const GridPoint(8, 8): JewelColor.ruby}),
        throwsRangeError,
      );
    });

    test('supports non-standard sizes for future board variants', () {
      final board = Board.empty(width: 6, height: 9);
      expect(board.cellCount, 54);
      expect(board.inBounds(5, 8), isTrue);
      expect(board.inBounds(6, 0), isFalse);
      expect(() => Board.empty(width: 0), throwsArgumentError);
    });
  });
}
