import 'package:flutter_test/flutter_test.dart';
import 'package:jewel_lines/game/models/grid_point.dart';
import 'package:jewel_lines/game/models/piece_catalogue.dart';
import 'package:jewel_lines/game/models/piece_shape.dart';

void main() {
  group('PieceCatalogue', () {
    test('contains exactly the 16 base shapes', () {
      expect(PieceCatalogue.all, hasLength(16));
    });

    test('shape IDs are unique and resolvable', () {
      final ids = PieceCatalogue.all.map((s) => s.id).toList();
      expect(ids.toSet(), hasLength(ids.length));
      for (final shape in PieceCatalogue.all) {
        expect(PieceCatalogue.byId(shape.id), same(shape));
      }
      expect(PieceCatalogue.byId('nope'), isNull);
    });

    for (final shape in PieceCatalogue.all) {
      group(shape.id, () {
        test('has 1–9 blocks with no duplicate coordinates', () {
          expect(shape.blockCount, inInclusiveRange(1, 9));
          expect(shape.cells.toSet(), hasLength(shape.cells.length));
        });

        test('is normalised to (0,0) with matching bounds', () {
          final xs = shape.cells.map((c) => c.x);
          final ys = shape.cells.map((c) => c.y);
          expect(xs.reduce((a, b) => a < b ? a : b), 0);
          expect(ys.reduce((a, b) => a < b ? a : b), 0);
          expect(shape.width, xs.reduce((a, b) => a > b ? a : b) + 1);
          expect(shape.height, ys.reduce((a, b) => a > b ? a : b) + 1);
          expect(shape.width, lessThanOrEqualTo(5));
          expect(shape.height, lessThanOrEqualTo(5));
        });

        test('cells are orthogonally connected', () {
          final cells = shape.cells.toSet();
          final seen = <GridPoint>{shape.cells.first};
          final queue = [shape.cells.first];
          while (queue.isNotEmpty) {
            final p = queue.removeLast();
            for (final d in const [
              GridPoint(1, 0),
              GridPoint(-1, 0),
              GridPoint(0, 1),
              GridPoint(0, -1),
            ]) {
              final n = p + d;
              if (cells.contains(n) && seen.add(n)) queue.add(n);
            }
          }
          expect(seen, hasLength(cells.length));
        });
      });
    }

    test('exact coordinates of each shape', () {
      Set<GridPoint> pts(List<List<int>> l) =>
          l.map((e) => GridPoint(e[0], e[1])).toSet();
      final expected = <String, Set<GridPoint>>{
        'domino': pts([
          [0, 0],
          [1, 0],
        ]),
        'line3': pts([
          [0, 0],
          [1, 0],
          [2, 0],
        ]),
        'line4': pts([
          [0, 0],
          [1, 0],
          [2, 0],
          [3, 0],
        ]),
        'line5': pts([
          [0, 0],
          [1, 0],
          [2, 0],
          [3, 0],
          [4, 0],
        ]),
        'square': pts([
          [0, 0],
          [1, 0],
          [0, 1],
          [1, 1],
        ]),
        'big_square': {
          for (var y = 0; y < 3; y++)
            for (var x = 0; x < 3; x++) GridPoint(x, y),
        },
        'l': pts([
          [0, 0],
          [0, 1],
          [0, 2],
          [1, 2],
        ]),
        't': pts([
          [0, 0],
          [1, 0],
          [2, 0],
          [1, 1],
        ]),
        'zigzag': pts([
          [0, 0],
          [1, 0],
          [1, 1],
          [2, 1],
        ]),
        's': pts([
          [1, 0],
          [2, 0],
          [0, 1],
          [1, 1],
        ]),
        'corner': pts([
          [0, 0],
          [1, 0],
          [0, 1],
        ]),
        'big_corner': pts([
          [0, 0],
          [1, 0],
          [2, 0],
          [0, 1],
          [0, 2],
        ]),
        'rectangle': pts([
          [0, 0],
          [1, 0],
          [2, 0],
          [0, 1],
          [1, 1],
          [2, 1],
        ]),
        'v_line3': pts([
          [0, 0],
          [0, 1],
          [0, 2],
        ]),
        'v_domino': pts([
          [0, 0],
          [0, 1],
        ]),
        'j': pts([
          [1, 0],
          [1, 1],
          [1, 2],
          [0, 2],
        ]),
      };
      expect(
        expected.keys.toSet(),
        PieceCatalogue.all.map((s) => s.id).toSet(),
      );
      for (final shape in PieceCatalogue.all) {
        expect(shape.cells.toSet(), expected[shape.id], reason: shape.id);
      }
    });

    test('size groups follow the design document', () {
      Set<String> group(SizeGroup g) => PieceCatalogue.all
          .where((s) => s.sizeGroup == g)
          .map((s) => s.id)
          .toSet();
      expect(group(SizeGroup.small), {
        'domino',
        'corner',
        'line3',
        'v_line3',
        'v_domino',
      });
      expect(group(SizeGroup.medium), {
        'line4',
        'square',
        'l',
        'j',
        't',
        'zigzag',
        's',
      });
      expect(group(SizeGroup.large), {
        'line5',
        'big_corner',
        'rectangle',
        'big_square',
      });
    });

    test('cell list is unmodifiable', () {
      expect(
        () => PieceCatalogue.domino.cells.add(const GridPoint(5, 5)),
        throwsUnsupportedError,
      );
    });
  });
}
