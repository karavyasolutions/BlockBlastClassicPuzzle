import 'package:flutter_test/flutter_test.dart';
import 'package:jewel_lines/game/logic/feedback_text.dart';
import 'package:jewel_lines/game/logic/line_clear_service.dart';
import 'package:jewel_lines/game/logic/scoring_service.dart';
import 'package:jewel_lines/game/logic/turn_resolver.dart';
import 'package:jewel_lines/game/models/board.dart';
import 'package:jewel_lines/game/models/grid_point.dart';
import 'package:jewel_lines/game/models/jewel_color.dart';
import 'package:jewel_lines/game/models/piece.dart';
import 'package:jewel_lines/game/models/piece_catalogue.dart';

/// Builds a board from 8 strings: '#' = occupied, '.' = empty.
Board boardFrom(List<String> rows) {
  final b = Board.empty();
  return b.withCells({
    for (var y = 0; y < rows.length; y++)
      for (var x = 0; x < rows[y].length; x++)
        if (rows[y][x] == '#') GridPoint(x, y): JewelColor.sapphire,
  });
}

ScoreBreakdown score(
  int lines, {
  ComboState combo = ComboState.none,
  int blocks = 3,
  bool empty = false,
}) => ScoringService.score(
  blocksPlaced: blocks,
  linesCleared: lines,
  combo: combo,
  boardEmptyAfter: empty,
);

void main() {
  group('ScoringService', () {
    test('base line points: 1→10, 2→40, 3→90, 4→160', () {
      expect(ScoringService.baseLinePoints(0), 0);
      expect(ScoringService.baseLinePoints(1), 10);
      expect(ScoringService.baseLinePoints(2), 40);
      expect(ScoringService.baseLinePoints(3), 90);
      expect(ScoringService.baseLinePoints(4), 160);
    });

    test('placement only scores 1 point per block', () {
      final s = score(0, blocks: 5);
      expect(s.placementPoints, 5);
      expect(s.linePoints, 0);
      expect(s.total, 5);
    });

    test('first clear uses ×1, consecutive clears increase the multiplier', () {
      var combo = ComboState.none;
      final multipliers = <int>[];
      for (var i = 0; i < 4; i++) {
        final s = score(1, combo: combo);
        multipliers.add(s.multiplier);
        combo = s.comboAfter;
      }
      expect(multipliers, [1, 2, 3, 4]);
    });

    test('combo multiplier caps at ×8', () {
      var combo = ComboState.none;
      late ScoreBreakdown s;
      for (var i = 0; i < 12; i++) {
        s = score(1, combo: combo);
        combo = s.comboAfter;
      }
      expect(s.multiplier, 8);
      expect(s.linePoints, 80);
    });

    test('combo survives two misses and resets on the third', () {
      var combo = score(1).comboAfter; // streak 1
      combo = score(1, combo: combo).comboAfter; // streak 2
      combo = score(0, combo: combo).comboAfter; // miss 1
      combo = score(0, combo: combo).comboAfter; // miss 2
      expect(combo, const ComboState(streak: 2, misses: 2));
      expect(score(1, combo: combo).multiplier, 3); // still alive

      combo = score(0, combo: combo).comboAfter; // miss 3 → reset
      expect(combo, ComboState.none);
      expect(score(1, combo: combo).multiplier, 1);
    });

    test('a clear resets the miss counter', () {
      var combo = score(1).comboAfter;
      combo = score(0, combo: combo).comboAfter;
      combo = score(0, combo: combo).comboAfter;
      combo = score(1, combo: combo).comboAfter;
      expect(combo, const ComboState(streak: 2, misses: 0));
    });

    test('misses without an active combo stay at no combo', () {
      var combo = ComboState.none;
      for (var i = 0; i < 5; i++) {
        combo = score(0, combo: combo).comboAfter;
      }
      expect(combo, ComboState.none);
    });

    test(
      'order: placement + base × multiplier + unmultiplied perfect clear',
      () {
        const combo = ComboState(streak: 2); // next clear is ×3
        final s = score(2, combo: combo, blocks: 4, empty: true);
        expect(s.placementPoints, 4);
        expect(s.baseLinePoints, 40);
        expect(s.multiplier, 3);
        expect(s.linePoints, 120);
        expect(s.perfectClearBonus, 300);
        expect(s.total, 4 + 120 + 300);
      },
    );

    test(
      'perfect clear needs a clear: an empty board alone gives no bonus',
      () {
        expect(score(0, empty: true).perfectClearBonus, 0);
        expect(score(1, empty: false).perfectClearBonus, 0);
        expect(score(1, empty: true).perfectClearBonus, 300);
      },
    );

    test('rejects nonsense input', () {
      expect(() => score(0, blocks: 0), throwsArgumentError);
      expect(() => score(-1), throwsArgumentError);
    });
  });

  group('LineClearService.clear', () {
    test('clears a row and leaves other cells untouched', () {
      final board = boardFrom([
        '#.......',
        '########',
        '.......#',
        '........',
        '........',
        '........',
        '........',
        '........',
      ]);
      final lines = LineClearService.findCompleted(board);
      final after = LineClearService.clear(board, lines);
      expect(after.occupiedCount, 2);
      expect(after.isOccupied(0, 0), isTrue);
      expect(after.isOccupied(7, 2), isTrue);
      // Remaining blocks do not shift (no gravity).
      for (var x = 0; x < 8; x++) {
        expect(after.isOccupied(x, 1), isFalse);
      }
    });

    test('crossing row and column clear 15 cells, each once', () {
      final board = boardFrom([
        '...#....',
        '...#....',
        '########',
        '...#....',
        '...#....',
        '...#....',
        '...#...#',
        '...#....',
      ]);
      final lines = LineClearService.findCompleted(board);
      expect(lines.rows, [2]);
      expect(lines.columns, [3]);
      final after = LineClearService.clear(board, lines);
      expect(board.occupiedCount - after.occupiedCount, 15);
      expect(after.occupiedCount, 1);
      expect(after.isOccupied(7, 6), isTrue);
    });

    test('clearing is deterministic', () {
      final board = boardFrom([
        '########',
        '#.......',
        '#.......',
        '#.......',
        '#.......',
        '#.......',
        '#.......',
        '#......#',
      ]);
      final lines = LineClearService.findCompleted(board);
      final a = LineClearService.clear(board, lines);
      final b = LineClearService.clear(board, lines);
      for (var y = 0; y < 8; y++) {
        for (var x = 0; x < 8; x++) {
          expect(a.cellAt(x, y), b.cellAt(x, y));
        }
      }
      expect(a.occupiedCount, 1);
    });

    test('no lines → same board instance', () {
      final board = boardFrom(['#']);
      expect(LineClearService.clear(board, CompletedLines.none), same(board));
    });
  });

  group('TurnResolver', () {
    Piece piece(String id) =>
        Piece(id: 1, shape: PieceCatalogue.byId(id)!, color: JewelColor.ruby);

    TurnResult resolve(
      Board b,
      String shape,
      int x,
      int y, [
      ComboState combo = ComboState.none,
    ]) => TurnResolver.resolve(
      board: b,
      piece: piece(shape),
      origin: GridPoint(x, y),
      combo: combo,
    );

    test('placement without clears', () {
      final r = resolve(Board.empty(), 'square', 3, 3);
      expect(r.board.occupiedCount, 4);
      expect(r.outcome.clearedAny, isFalse);
      expect(r.outcome.score.total, 4);
    });

    test('single line: 2 blocks + 10', () {
      final r = resolve(boardFrom(['......##', '..######']), 'domino', 0, 1);
      // Row 1 had 6 blocks; the domino fills (0,1),(1,1).
      expect(r.outcome.lines.rows, [1]);
      expect(r.outcome.score.total, 2 + 10);
      expect(r.outcome.clearedCells, hasLength(8));
      expect(r.outcome.clearedCells[const GridPoint(0, 1)], JewelColor.ruby);
      expect(r.board.occupiedCount, 2);
    });

    test('two lines at once: 40 points', () {
      final board = boardFrom(['..######', '..######']);
      final r = resolve(board, 'square', 0, 0);
      expect(r.outcome.lines.count, 2);
      expect(r.outcome.score.total, 4 + 40 + 300); // board ends empty
      expect(r.outcome.isPerfectClear, isTrue);
    });

    test('three lines (2 rows + 1 column) with intersections: 90 points', () {
      final board = boardFrom([
        '#.######',
        '#.######',
        '.#......',
        '.#......',
        '.#......',
        '.#......',
        '.#......',
        '.#....#.',
      ]);
      // A vertical domino at (1,0) completes rows 0, 1 and column 1.
      final r = resolve(board, 'v_domino', 1, 0);
      expect(r.outcome.lines.rows, [0, 1]);
      expect(r.outcome.lines.columns, [1]);
      expect(r.outcome.score.baseLinePoints, 90);
      expect(r.outcome.clearedCells, hasLength(8 + 8 + 8 - 2));
      expect(r.board.occupiedCount, 1);
      expect(r.board.isOccupied(6, 7), isTrue);
      expect(r.outcome.isPerfectClear, isFalse);
    });

    test('four lines in one placement scores 160 base', () {
      // Rows 0–2 need (1,y); column 1 needs rows 0–7. A vertical line of 3
      // at (1,0) completes rows 0,1,2; column 1 is filled below already.
      final board = boardFrom([
        '#.######',
        '#.######',
        '#.######',
        '.#......',
        '.#......',
        '.#......',
        '.#......',
        '.#......',
      ]);
      final r = resolve(board, 'v_line3', 1, 0);
      expect(r.outcome.lines.rows, [0, 1, 2]);
      expect(r.outcome.lines.columns, [1]);
      expect(r.outcome.lines.count, 4);
      expect(r.outcome.score.baseLinePoints, 160);
      expect(r.outcome.score.total, 3 + 160 + 300);
      expect(r.board.isEmpty, isTrue);
    });

    test('combo carries through resolve', () {
      final board = boardFrom(['..######']);
      final r = resolve(board, 'domino', 0, 0, const ComboState(streak: 3));
      expect(r.outcome.score.multiplier, 4);
      expect(r.outcome.score.linePoints, 40);
    });

    test('feedback words', () {
      PlacementOutcome withLines(int rows, {bool perfect = false}) =>
          PlacementOutcome(
            piece: piece('domino'),
            origin: const GridPoint(0, 0),
            lines: CompletedLines(
              rows: List.generate(rows, (i) => i),
              columns: const [],
            ),
            clearedCells: const {},
            score: ScoreBreakdown(
              placementPoints: 2,
              baseLinePoints: ScoringService.baseLinePoints(rows),
              multiplier: 1,
              perfectClearBonus: perfect ? 300 : 0,
              comboAfter: ComboState.none,
            ),
          );
      expect(FeedbackText.headline(withLines(0)), isNull);
      expect(FeedbackText.headline(withLines(1)), 'Nice!');
      expect(FeedbackText.headline(withLines(2)), 'Great!');
      expect(FeedbackText.headline(withLines(3)), 'Awesome!');
      expect(FeedbackText.headline(withLines(4)), 'Superb!');
      expect(FeedbackText.headline(withLines(1, perfect: true)), 'Perfect!');
      expect(FeedbackText.isBigClear(withLines(2)), isFalse);
      expect(FeedbackText.isBigClear(withLines(3)), isTrue);
      expect(FeedbackText.isBigClear(withLines(1, perfect: true)), isTrue);
    });
  });
}
