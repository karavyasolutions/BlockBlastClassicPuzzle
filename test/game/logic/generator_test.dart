import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:jewel_lines/game/logic/game_over_checker.dart';
import 'package:jewel_lines/game/logic/piece_generator.dart';
import 'package:jewel_lines/game/logic/placement_validator.dart';
import 'package:jewel_lines/game/models/board.dart';
import 'package:jewel_lines/game/models/grid_point.dart';
import 'package:jewel_lines/game/models/jewel_color.dart';
import 'package:jewel_lines/game/models/piece.dart';
import 'package:jewel_lines/game/models/piece_catalogue.dart';
import 'package:jewel_lines/game/models/piece_shape.dart';

import '../../helpers/boards.dart';

Board randomBoard(Random r, double fill) => Board.empty().withCells({
  for (var y = 0; y < 8; y++)
    for (var x = 0; x < 8; x++)
      if (r.nextDouble() < fill) GridPoint(x, y): JewelColor.ruby,
});

List<String> ids(List<Piece> set) => set.map((p) => p.shape.id).toList();

void main() {
  group('PieceGenerator determinism', () {
    test('same seed + same inputs → same sequence', () {
      final a = PieceGenerator(random: Random(42));
      final b = PieceGenerator(random: Random(42));
      final board = randomBoard(Random(1), 0.5);
      for (var i = 0; i < 20; i++) {
        final sa = a.nextSet(board: board, score: i * 300, firstId: i * 3);
        final sb = b.nextSet(board: board, score: i * 300, firstId: i * 3);
        expect(ids(sa), ids(sb));
        expect(sa.map((p) => p.color), sb.map((p) => p.color));
      }
    });

    test('daily seed: same date repeats, different dates differ', () {
      List<String> seq(DateTime d) {
        final g = PieceGenerator.forDate(d);
        return [
          for (var i = 0; i < 10; i++)
            ...ids(g.nextSet(board: Board.empty(), score: 0, firstId: 0)),
        ];
      }

      expect(seq(DateTime(2026, 12, 15)), seq(DateTime(2026, 12, 15, 23, 59)));
      expect(seq(DateTime(2026, 12, 15)), isNot(seq(DateTime(2026, 12, 16))));
      expect(PieceGenerator.dateSeed(DateTime(2026, 1, 2)), 20260102);
    });

    test('assigns consecutive ids from firstId', () {
      final set = PieceGenerator(random: Random(3))
          .nextSet(board: Board.empty(), score: 0, firstId: 7);
      expect(set.map((p) => p.id), [7, 8, 9]);
    });
  });

  group('PieceGenerator fairness', () {
    test('every set has a legal move whenever any shape can fit '
        '(2000 random boards)', () {
      final r = Random(2026);
      final gen = PieceGenerator(random: Random(7));
      var checked = 0;
      for (var i = 0; i < 2000; i++) {
        final board = randomBoard(r, 0.3 + r.nextDouble() * 0.65);
        final anyFits = PieceCatalogue.all.any(
          (s) => PlacementValidator.fitsAnywhere(board, s),
        );
        final set = gen.nextSet(
          board: board,
          score: r.nextInt(12000),
          firstId: 0,
        );
        expect(set, hasLength(3));
        if (anyFits) {
          checked++;
          expect(
            GameOverChecker.isGameOver(board, set),
            isFalse,
            reason: 'board #$i gave ${ids(set)}',
          );
        }
      }
      expect(checked, greaterThan(500)); // the test really exercised it
    });

    test('on an empty board all three pieces always fit', () {
      final gen = PieceGenerator(random: Random(5));
      for (var i = 0; i < 200; i++) {
        final set = gen.nextSet(board: Board.empty(), score: 0, firstId: 0);
        expect(
          set.every(
            (p) => PlacementValidator.fitsAnywhere(Board.empty(), p.shape),
          ),
          isTrue,
        );
      }
    });

    test(
      'falls back to a fitting small set when random picks keep failing',
      () {
        final board = onlyDominoFits();
        final fitting = PieceCatalogue.all
            .where((s) => PlacementValidator.fitsAnywhere(board, s))
            .map((s) => s.id)
            .toSet();
        expect(fitting, {'single', 'domino', 'v_domino', 'corner_tr'});
        for (var seed = 0; seed < 50; seed++) {
          final set = PieceGenerator(random: Random(seed))
              .nextSet(board: board, score: 0, firstId: 0);
          expect(
            set.any((p) => fitting.contains(p.shape.id)),
            isTrue,
            reason: 'seed $seed gave ${ids(set)}',
          );
        }
      },
    );

    test('a truly full board still returns a set (game over follows)', () {
      final full = randomBoard(Random(0), 1.1);
      expect(full.occupiedCount, 64);
      final set = PieceGenerator(random: Random(1))
          .nextSet(board: full, score: 0, firstId: 0);
      expect(set, hasLength(3));
      expect(GameOverChecker.isGameOver(full, set), isTrue);
    });
  });

  group('PieceGenerator weights', () {
    double groupWeight(Map<PieceShape, double> w, SizeGroup g) => w.entries
        .where((e) => e.key.sizeGroup == g)
        .fold(0.0, (a, e) => a + e.value);

    test('below 40% occupancy, large pieces are boosted', () {
      final w = PieceGenerator.weightsFor(Board.empty(), 0);
      expect(w[PieceCatalogue.line5], greaterThan(w[PieceCatalogue.line4]!));
      expect(
        w[PieceCatalogue.bigSquare],
        greaterThan(w[PieceCatalogue.square]!),
      );
    });

    test('between 40% and 65% weights are neutral', () {
      final board = randomBoard(Random(9), 0.5);
      expect(board.occupancy, inInclusiveRange(0.4, 0.65));
      final w = PieceGenerator.weightsFor(board, 0);
      for (final e in w.entries) {
        expect(e.value, PieceGenerator.baseWeight(e.key), reason: e.key.id);
      }
    });

    test('above 65% occupancy, small and line-completing pieces dominate', () {
      final board = boardFrom([
        '########',
        '########',
        '########',
        '########',
        '#####...',
        '##......',
        '###.....',
        '........',
      ]);
      expect(board.occupancy, greaterThan(0.65));
      final w = PieceGenerator.weightsFor(board, 0);
      expect(
        groupWeight(w, SizeGroup.small),
        greaterThan(groupWeight(w, SizeGroup.large)),
      );
      // line3 at (5,4) completes row 4 → extra boost over v_line3? Both
      // can complete something; compare a non-completer: big_square cannot
      // complete a line here and is damped.
      expect(
        PieceGenerator.canCompleteLine(board, PieceCatalogue.line3),
        isTrue,
      );
      expect(
        w[PieceCatalogue.line3],
        PieceGenerator.baseWeight(PieceCatalogue.line3) *
            GeneratorTuning.smallBoostWhenFull *
            GeneratorTuning.lineCompleterBoostWhenFull,
      );
    });

    test('awkward shapes ramp up after score 3000', () {
      double zig(int score) =>
          PieceGenerator.weightsFor(
            randomBoard(Random(9), 0.5),
            score,
          )[PieceCatalogue.zigzag]! /
          PieceGenerator.baseWeight(PieceCatalogue.zigzag);
      expect(zig(0), 1.0);
      expect(zig(3000), 1.0);
      expect(zig(6500), closeTo(1.5, 1e-9));
      expect(zig(10000), 2.0);
      expect(zig(50000), 2.0);
      final w = PieceGenerator.weightsFor(randomBoard(Random(9), 0.5), 10000);
      double rel(PieceShape s) => w[s]! / PieceGenerator.baseWeight(s);
      expect(rel(PieceCatalogue.sPiece), 2.0);
      expect(rel(PieceCatalogue.vSPiece), 2.0);
      expect(rel(PieceCatalogue.vZigzag), 2.0);
      expect(rel(PieceCatalogue.bigSquare), 2.0);
      expect(rel(PieceCatalogue.tPiece), 1.0);
    });

    test('each family weighs the same in total, single box half', () {
      final totals = <String, double>{};
      for (final shape in PieceCatalogue.all) {
        totals[shape.family] =
            (totals[shape.family] ?? 0) + PieceGenerator.baseWeight(shape);
      }
      for (final e in totals.entries) {
        expect(
          e.value,
          closeTo(e.key == 'single' ? 0.5 : 1.0, 1e-9),
          reason: e.key,
        );
      }
    });

    test('every direction of a family turns up in play', () {
      final gen = PieceGenerator(random: Random(3));
      final seen = <String>{};
      for (var i = 0; i < 1500; i++) {
        seen.addAll(
          gen
              .nextSet(board: Board.empty(), score: 0, firstId: 0)
              .map((p) => p.shape.id),
        );
      }
      expect(seen, PieceCatalogue.all.map((s) => s.id).toSet());
    });

    test('large pieces appear more on an empty board than a crowded one', () {
      int largeCount(Board board) {
        final gen = PieceGenerator(random: Random(11));
        var n = 0;
        for (var i = 0; i < 400; i++) {
          n += gen
              .nextSet(board: board, score: 0, firstId: 0)
              .where((p) => p.shape.sizeGroup == SizeGroup.large)
              .length;
        }
        return n;
      }

      final crowded = boardFrom([
        '#######.',
        '####...#',
        '#######.',
        '##...###',
        '#######.',
        '####....',
        '####....',
        '####....',
      ]);
      expect(crowded.occupancy, greaterThan(0.65));
      expect(largeCount(Board.empty()), greaterThan(largeCount(crowded) * 2));
    });
  });

  group('GameOverChecker', () {
    final domino = Piece(
      id: 1,
      shape: PieceCatalogue.domino,
      color: JewelColor.ruby,
    );
    final big = Piece(
      id: 2,
      shape: PieceCatalogue.bigSquare,
      color: JewelColor.ruby,
    );
    final line5 = Piece(
      id: 3,
      shape: PieceCatalogue.line5,
      color: JewelColor.ruby,
    );

    test('an empty tray is not game over', () {
      expect(
        GameOverChecker.isGameOver(onlyDominoFits(), [null, null, null]),
        isFalse,
      );
    });

    test('examines every remaining piece', () {
      final board = onlyDominoFits();
      expect(GameOverChecker.isGameOver(board, [big, line5, domino]), isFalse);
      expect(GameOverChecker.isGameOver(board, [big, null, line5]), isTrue);
      expect(GameOverChecker.isGameOver(board, [null, domino, null]), isFalse);
    });
  });
}
