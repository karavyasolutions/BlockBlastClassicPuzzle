import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:jewel_lines/data/local/key_value_store.dart';
import 'package:jewel_lines/data/models/game_snapshot.dart';
import 'package:jewel_lines/data/repositories/game_repository.dart';
import 'package:jewel_lines/features/gameplay/game_autosave.dart';
import 'package:jewel_lines/game/controllers/drag_controller.dart';
import 'package:jewel_lines/game/controllers/game_controller.dart';
import 'package:jewel_lines/game/logic/placement_validator.dart';
import 'package:jewel_lines/game/logic/scoring_service.dart';
import 'package:jewel_lines/game/models/game_mode.dart';
import 'package:jewel_lines/game/models/grid_point.dart';
import 'package:jewel_lines/game/models/jewel_color.dart';
import 'package:jewel_lines/game/models/piece.dart';
import 'package:jewel_lines/game/models/piece_catalogue.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/boards.dart';

Piece p(int id, String shape, [JewelColor c = JewelColor.ruby]) =>
    Piece(id: id, shape: PieceCatalogue.byId(shape)!, color: c);

void main() {
  group('Game over', () {
    test('detected after the last fitting piece is placed', () {
      final game = GameController(
        board: onlyDominoFits(),
        tray: [p(1, 'domino'), p(2, 'line5'), p(3, 'big_square')],
      );
      expect(game.isGameOver, isFalse);
      expect(
        game.tryPlace(slot: 0, pieceId: 1, origin: const GridPoint(0, 0)),
        isTrue,
      );
      expect(game.isGameOver, isTrue);
      // No further moves or drags are accepted.
      expect(
        game.tryPlace(slot: 1, pieceId: 2, origin: const GridPoint(0, 0)),
        isFalse,
      );
      final drag = DragController(
        game: game,
        gridRect: () => const Rect.fromLTWH(0, 0, 320, 320),
      );
      expect(drag.start(slot: 1, pointer: 1, position: Offset.zero), isFalse);
      game.dispose();
    });

    test(
      'not game over while a piece fits only after another clears a line',
      () {
        final board = boardFrom([
          '.#######',
          '#.######',
          '##.#####',
          '###.####',
          '####.###',
          '#####.##',
          '######..',
          '#.#.#.#.',
        ]);
        expect(
          PlacementValidator.fitsAnywhere(board, PieceCatalogue.line5),
          isFalse,
        );
        final game = GameController(
          board: board,
          tray: [p(1, 'domino'), p(2, 'line5'), null],
        );
        expect(game.isGameOver, isFalse); // the domino fits
        game.tryPlace(slot: 0, pieceId: 1, origin: const GridPoint(6, 6));
        expect(game.linesCleared, greaterThan(0));
        expect(game.isGameOver, isFalse); // line5 now fits in the cleared row
        expect(
          game.tryPlace(slot: 1, pieceId: 2, origin: const GridPoint(0, 6)),
          isTrue,
        );
        game.dispose();
      },
    );

    test('a starting position with no fit is game over immediately', () {
      final game = GameController(
        board: onlyDominoFits(),
        tray: [p(1, 'line5'), p(2, 'big_square'), null],
      );
      expect(game.isGameOver, isTrue);
      game.dispose();
    });

    test('newGame resets state but keeps the best score', () {
      final game = GameController(
        board: onlyDominoFits(),
        bestScore: 1,
        tray: [p(1, 'domino'), p(2, 'line5'), p(3, 'big_square')],
      );
      game.tryPlace(slot: 0, pieceId: 1, origin: const GridPoint(0, 0));
      expect(game.isGameOver, isTrue);
      expect(game.isNewBest, isTrue);
      game.newGame();
      expect(game.isGameOver, isFalse);
      expect(game.board.isEmpty, isTrue);
      expect(game.score, 0);
      expect(game.linesCleared, 0);
      expect(game.combo, ComboState.none);
      expect(game.bestScore, 2);
      expect(game.isNewBest, isFalse);
      expect(game.tray.whereType<Piece>(), hasLength(3));
      game.dispose();
    });
  });

  test('a full Classic game can be played to game over with random moves', () {
    final r = Random(99);
    final game = GameController(random: Random(5));
    var moves = 0;
    while (!game.isGameOver && moves < 2000) {
      final options = <(int, Piece, GridPoint)>[];
      for (var s = 0; s < 3; s++) {
        final piece = game.tray[s];
        if (piece == null) continue;
        for (var y = 0; y < 8; y++) {
          for (var x = 0; x < 8; x++) {
            if (PlacementValidator.canPlace(
              game.board,
              piece.shape,
              GridPoint(x, y),
            )) {
              options.add((s, piece, GridPoint(x, y)));
            }
          }
        }
      }
      expect(options, isNotEmpty, reason: 'not game over but no legal move');
      final (slot, piece, origin) = options[r.nextInt(options.length)];
      expect(
        game.tryPlace(slot: slot, pieceId: piece.id, origin: origin),
        isTrue,
      );
      moves++;
    }
    expect(game.isGameOver, isTrue);
    expect(game.score, greaterThan(0));
    game.dispose();
  });

  group('GameSnapshot', () {
    GameSnapshot sample() => GameSnapshot(
      mode: GameMode.classic,
      board: boardFrom(['#..', '.#.'])
          .withCells({const GridPoint(7, 7): JewelColor.topaz}),
      tray: [p(4, 'zigzag', JewelColor.aqua), null, p(6, 'j')],
      score: 1234,
      linesCleared: 17,
      combo: const ComboState(streak: 3, misses: 1),
      nextPieceId: 7,
    );

    test('round-trips through JSON exactly', () {
      final s = sample();
      final back = GameSnapshot.fromJson(jsonDecode(jsonEncode(s.toJson())))!;
      expect(back.mode, s.mode);
      for (var y = 0; y < 8; y++) {
        for (var x = 0; x < 8; x++) {
          expect(back.board.cellAt(x, y), s.board.cellAt(x, y));
        }
      }
      expect(back.tray.map((e) => e?.id), [4, null, 6]);
      expect(back.tray[0]!.shape, PieceCatalogue.zigzag);
      expect(back.tray[0]!.color, JewelColor.aqua);
      expect(back.score, 1234);
      expect(back.linesCleared, 17);
      expect(back.combo, const ComboState(streak: 3, misses: 1));
      expect(back.nextPieceId, 7);
    });

    test('rejects corrupted or unknown data instead of crashing', () {
      Map<String, Object?> json() =>
          jsonDecode(jsonEncode(sample().toJson())) as Map<String, Object?>;
      expect(GameSnapshot.fromJson(null), isNull);
      expect(GameSnapshot.fromJson('nope'), isNull);
      expect(GameSnapshot.fromJson(json()..['v'] = 99), isNull);
      expect(GameSnapshot.fromJson(json()..['mode'] = 'arcade'), isNull);
      expect(GameSnapshot.fromJson(json()..['cells'] = [null]), isNull);
      expect(GameSnapshot.fromJson(json()..['score'] = -5), isNull);
      expect(GameSnapshot.fromJson(json()..['score'] = 'lots'), isNull);
      final badShape = json();
      ((badShape['tray'] as List)[0] as Map)['shape'] = 'hexagon';
      expect(GameSnapshot.fromJson(badShape), isNull);
      final badColor = json();
      (badColor['cells'] as List)[0] = 'plaid';
      expect(GameSnapshot.fromJson(badColor), isNull);
    });

    test('restore reproduces the game and continues with fresh ids', () {
      final restored = GameController.restore(
        sample(),
        bestScore: 5000,
        generator: null,
      );
      expect(restored.score, 1234);
      expect(restored.bestScore, 5000);
      expect(restored.linesCleared, 17);
      expect(restored.combo.streak, 3);
      expect(restored.board.cellAt(7, 7), JewelColor.topaz);
      expect(restored.tray.map((e) => e?.id), [4, null, 6]);
      // Use the remaining pieces → the refill continues from nextPieceId.
      restored.tryPlace(slot: 0, pieceId: 4, origin: const GridPoint(3, 3));
      restored.tryPlace(slot: 2, pieceId: 6, origin: const GridPoint(5, 0));
      expect(restored.tray.map((e) => e!.id), [7, 8, 9]);
      restored.dispose();
    });

    test('restored score above the stored best becomes the best', () {
      final r = GameController.restore(sample(), bestScore: 100);
      expect(r.bestScore, 1234);
      expect(r.isNewBest, isTrue);
      r.dispose();
    });
  });

  group('GameRepository', () {
    test('best score per mode only goes up', () async {
      final repo = GameRepository(InMemoryKeyValueStore());
      expect(repo.bestScore(GameMode.classic), 0);
      await repo.recordScore(GameMode.classic, 300);
      await repo.recordScore(GameMode.classic, 120);
      await repo.recordScore(GameMode.daily, 50);
      expect(repo.bestScore(GameMode.classic), 300);
      expect(repo.bestScore(GameMode.daily), 50);
      expect(repo.bestScore(GameMode.timeRush), 0);
    });

    test('active game save, load and clear', () async {
      final repo = GameRepository(InMemoryKeyValueStore());
      expect(repo.loadActiveGame(GameMode.classic), isNull);
      final game = GameController(random: Random(1));
      await repo.saveActiveGame(game.snapshot());
      expect(
        repo.loadActiveGame(GameMode.classic)?.tray.map((e) => e?.id),
        game.tray.map((e) => e?.id),
      );
      expect(repo.loadActiveGame(GameMode.daily), isNull);
      await repo.clearActiveGame(GameMode.classic);
      expect(repo.loadActiveGame(GameMode.classic), isNull);
      game.dispose();
    });

    test('corrupted save is ignored and removed', () async {
      final store = InMemoryKeyValueStore();
      await store.setString('active_game.classic', '{not json');
      final repo = GameRepository(store);
      expect(repo.loadActiveGame(GameMode.classic), isNull);
      expect(store.values.containsKey('active_game.classic'), isFalse);

      await store.setString('active_game.classic', '{"v": 1, "mode": 3}');
      expect(repo.loadActiveGame(GameMode.classic), isNull);
    });
  });

  group('GameAutosave', () {
    test('saves after every move and when a new game starts', () async {
      final repo = GameRepository(InMemoryKeyValueStore());
      final game = GameController(
        tray: [p(1, 'square'), p(2, 'line3'), p(3, 't')],
      );
      final autosave = GameAutosave(game: game, repository: repo);

      game.tryPlace(slot: 0, pieceId: 1, origin: const GridPoint(0, 0));
      await Future<void>.delayed(Duration.zero);
      var saved = repo.loadActiveGame(GameMode.classic)!;
      expect(saved.score, 4);
      expect(saved.tray.map((e) => e?.id), [null, 2, 3]);
      expect(saved.board.occupiedCount, 4);
      expect(repo.bestScore(GameMode.classic), 4);

      game.newGame();
      await Future<void>.delayed(Duration.zero);
      saved = repo.loadActiveGame(GameMode.classic)!;
      expect(saved.score, 0);
      expect(saved.board.isEmpty, isTrue);
      expect(repo.bestScore(GameMode.classic), 4);
      autosave.dispose();
      game.dispose();
    });

    test('game over records the best score and removes the save', () async {
      final store = InMemoryKeyValueStore();
      final repo = GameRepository(store);
      final game = GameController(
        board: onlyDominoFits(),
        tray: [p(1, 'domino'), p(2, 'line5'), p(3, 'big_square')],
      );
      await repo.saveActiveGame(game.snapshot()); // an older save exists
      final autosave = GameAutosave(game: game, repository: repo);

      game.tryPlace(slot: 0, pieceId: 1, origin: const GridPoint(0, 0));
      await Future<void>.delayed(Duration.zero);
      expect(game.isGameOver, isTrue);
      expect(store.values.containsKey('active_game.classic'), isFalse);
      expect(repo.bestScore(GameMode.classic), 2);
      autosave.dispose();
      game.dispose();
    });
  });
}
