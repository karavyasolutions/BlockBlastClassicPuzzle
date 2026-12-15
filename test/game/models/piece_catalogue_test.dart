import 'package:flutter_test/flutter_test.dart';
import 'package:jewel_lines/game/models/grid_point.dart';
import 'package:jewel_lines/game/models/piece_catalogue.dart';
import 'package:jewel_lines/game/models/piece_shape.dart';

void main() {
  group('PieceCatalogue', () {
    test('contains the 16 base shapes plus 21 extra directions', () {
      expect(PieceCatalogue.all, hasLength(37));
    });

    test('families group the directions of one piece', () {
      Set<String> family(String f) => PieceCatalogue.all
          .where((s) => s.family == f)
          .map((s) => s.id)
          .toSet();
      expect(family('single'), {'single'});
      expect(family('domino'), {'domino', 'v_domino'});
      expect(family('line4'), {'line4', 'v_line4'});
      expect(family('line5'), {'line5', 'v_line5'});
      expect(family('corner'), {
        'corner',
        'corner_tr',
        'corner_bl',
        'corner_br',
      });
      expect(family('l'), {'l', 'l_flat', 'l_down', 'l_flat_up'});
      expect(family('j'), {'j', 'j_flat', 'j_down', 'j_flat_down'});
      expect(family('t'), {'t', 't_up', 't_right', 't_left'});
      expect(family('rectangle'), {'rectangle', 'v_rectangle'});
      expect(PieceCatalogue.families, hasLength(15));
      for (final shape in PieceCatalogue.all) {
        final members = PieceCatalogue.all.where(
          (s) => s.family == shape.family,
        );
        expect(PieceCatalogue.familySize(shape), members.length);
        // Directions of one piece always have the same number of blocks.
        expect(members.map((s) => s.blockCount).toSet(), {
          shape.blockCount,
        }, reason: shape.family);
      }
    });

    test('no two shapes have the same cells', () {
      final seen = <String, String>{};
      for (final shape in PieceCatalogue.all) {
        final key = (shape.cells.map((c) => '${c.x},${c.y}').toList()..sort())
            .join(';');
        expect(seen[key], isNull, reason: '${shape.id} == ${seen[key]}');
        seen[key] = shape.id;
      }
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
      // The extra directions, drawn as ASCII ('#' = block) and parsed here
      // independently of PieceShape.fromPattern.
      Set<GridPoint> art(String rows) {
        final out = <GridPoint>{};
        final lines = rows.split('/');
        for (var y = 0; y < lines.length; y++) {
          for (var x = 0; x < lines[y].length; x++) {
            if (lines[y][x] == '#') out.add(GridPoint(x, y));
          }
        }
        return out;
      }

      expected.addAll({
        'single': art('#'),
        'v_line4': art('#/#/#/#'),
        'v_line5': art('#/#/#/#/#'),
        'v_rectangle': art('##/##/##'),
        'corner_tr': art('##/.#'),
        'corner_bl': art('#./##'),
        'corner_br': art('.#/##'),
        'big_corner_tr': art('###/..#/..#'),
        'big_corner_bl': art('#../#../###'),
        'big_corner_br': art('..#/..#/###'),
        'l_flat': art('###/#..'),
        'l_down': art('##/.#/.#'),
        'l_flat_up': art('..#/###'),
        'j_flat': art('#../###'),
        'j_down': art('##/#./#.'),
        'j_flat_down': art('###/..#'),
        't_up': art('.#./###'),
        't_right': art('#./##/#.'),
        't_left': art('.#/##/.#'),
        'v_zigzag': art('.#/##/#.'),
        'v_s': art('#./##/.#'),
      });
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
        'single',
        'domino',
        'v_domino',
        'line3',
        'v_line3',
        'corner',
        'corner_tr',
        'corner_bl',
        'corner_br',
      });
      expect(group(SizeGroup.medium), {
        'line4',
        'v_line4',
        'square',
        'l',
        'l_flat',
        'l_down',
        'l_flat_up',
        'j',
        'j_flat',
        'j_down',
        'j_flat_down',
        't',
        't_up',
        't_right',
        't_left',
        'zigzag',
        'v_zigzag',
        's',
        'v_s',
      });
      expect(group(SizeGroup.large), {
        'line5',
        'v_line5',
        'rectangle',
        'v_rectangle',
        'big_corner',
        'big_corner_tr',
        'big_corner_bl',
        'big_corner_br',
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
