import 'dart:math';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:jewel_lines/game/controllers/drag_controller.dart';
import 'package:jewel_lines/game/controllers/game_controller.dart';
import 'package:jewel_lines/game/models/board.dart';
import 'package:jewel_lines/game/models/grid_point.dart';
import 'package:jewel_lines/game/models/jewel_color.dart';
import 'package:jewel_lines/game/models/piece.dart';
import 'package:jewel_lines/game/models/piece_catalogue.dart';

List<Piece?> fixedTray() => [
  Piece(id: 10, shape: PieceCatalogue.square, color: JewelColor.ruby),
  Piece(id: 11, shape: PieceCatalogue.domino, color: JewelColor.aqua),
  Piece(id: 12, shape: PieceCatalogue.line3, color: JewelColor.topaz),
];

void main() {
  group('GameController.tryPlace', () {
    test('valid placement updates board and uses the slot', () {
      final game = GameController(random: Random(1), tray: fixedTray());
      var notified = 0;
      game.addListener(() => notified++);
      expect(
        game.tryPlace(slot: 0, pieceId: 10, origin: const GridPoint(0, 0)),
        isTrue,
      );
      expect(game.board.occupiedCount, 4);
      expect(game.tray[0], isNull);
      expect(notified, 1);
    });

    test('invalid placement leaves board and tray untouched', () {
      final board = Board.empty().withCells({
        const GridPoint(1, 1): JewelColor.emerald,
      });
      final game = GameController(board: board, tray: fixedTray());
      expect(
        game.tryPlace(slot: 0, pieceId: 10, origin: const GridPoint(0, 0)),
        isFalse,
      );
      expect(
        game.tryPlace(slot: 0, pieceId: 10, origin: const GridPoint(7, 7)),
        isFalse,
      );
      expect(game.board, same(board));
      expect(game.tray[0]?.id, 10);
    });

    test('the same piece cannot be placed twice', () {
      final game = GameController(tray: fixedTray());
      expect(
        game.tryPlace(slot: 1, pieceId: 11, origin: const GridPoint(0, 0)),
        isTrue,
      );
      expect(
        game.tryPlace(slot: 1, pieceId: 11, origin: const GridPoint(0, 5)),
        isFalse,
      );
      expect(game.board.occupiedCount, 2);
    });

    test('mismatched piece id or bad slot is rejected', () {
      final game = GameController(tray: fixedTray());
      expect(
        game.tryPlace(slot: 0, pieceId: 11, origin: const GridPoint(0, 0)),
        isFalse,
      );
      expect(
        game.tryPlace(slot: 3, pieceId: 10, origin: const GridPoint(0, 0)),
        isFalse,
      );
      expect(game.board.isEmpty, isTrue);
    });

    test('tray refills with fresh pieces only after all three are used', () {
      final game = GameController(random: Random(2), tray: fixedTray());
      game.tryPlace(slot: 0, pieceId: 10, origin: const GridPoint(0, 0));
      game.tryPlace(slot: 1, pieceId: 11, origin: const GridPoint(0, 3));
      expect(game.tray.whereType<Piece>(), hasLength(1));
      game.tryPlace(slot: 2, pieceId: 12, origin: const GridPoint(0, 5));
      expect(game.tray.whereType<Piece>(), hasLength(3));
      expect(game.tray.map((p) => p!.id).toSet(), {13, 14, 15});
    });
  });

  group('DragController', () {
    // Board grid at (0,0) 320×320 → 40 px cells; lift 64 px.
    const grid = Rect.fromLTWH(0, 0, 320, 320);
    late GameController game;
    late DragController drag;

    setUp(() {
      game = GameController(random: Random(3), tray: fixedTray());
      drag = DragController(game: game, gridRect: () => grid);
    });

    // Pointer position that puts the shape's top-left on cell (x, y).
    Offset fingerFor(Piece piece, int x, int y) => Offset(
      x * 40 + piece.shape.width * 40 / 2,
      y * 40 + piece.shape.height * 40 + PieceLift.medium.offset,
    );

    test('lifts the piece above the finger at board scale', () {
      drag.start(slot: 0, pointer: 1, position: const Offset(160, 400));
      final rect = drag.pieceRect!;
      expect(rect.size, const Size(80, 80));
      expect(rect.bottom, 400 - PieceLift.medium.offset);
      expect(rect.center.dx, 160);
      expect(drag.activeSlot.value, 0);
    });

    test('lift setting changes the offset', () {
      drag.lift = PieceLift.high;
      drag.start(slot: 0, pointer: 1, position: const Offset(160, 400));
      expect(drag.pieceRect!.bottom, 400 - PieceLift.high.offset);
    });

    test('valid drop places the piece and returns to idle', () {
      final piece = game.tray[0]!;
      drag.start(slot: 0, pointer: 1, position: const Offset(160, 600));
      expect(drag.preview.value, isNull); // still over the tray
      drag.move(pointer: 1, position: fingerFor(piece, 2, 3));
      expect(drag.preview.value?.origin, const GridPoint(2, 3));
      expect(drag.preview.value?.isValid, isTrue);
      expect(drag.end(pointer: 1, position: fingerFor(piece, 2, 3)), isTrue);
      expect(game.board.cellAt(2, 3), JewelColor.ruby);
      expect(game.board.occupiedCount, 4);
      expect(drag.phase, DragPhase.idle);
      expect(drag.activeSlot.value, isNull);
    });

    test('invalid drop changes nothing and enters the return phase', () {
      game.debugSetBoard(
        Board.empty().withCells({const GridPoint(3, 3): JewelColor.amber}),
      );
      final before = game.board;
      final piece = game.tray[0]!;
      drag.start(slot: 0, pointer: 1, position: const Offset(160, 600));
      drag.move(pointer: 1, position: fingerFor(piece, 2, 2));
      expect(drag.preview.value?.isValid, isFalse);
      expect(drag.end(pointer: 1, position: fingerFor(piece, 2, 2)), isFalse);
      expect(game.board, same(before));
      expect(game.tray[0]?.id, piece.id);
      expect(drag.phase, DragPhase.returning);
      expect(drag.returnFrom, isNotNull);
      expect(drag.isBusy, isTrue);

      // Input is locked until the return animation completes.
      expect(drag.start(slot: 1, pointer: 2, position: Offset.zero), isFalse);
      drag.completeReturn();
      expect(drag.phase, DragPhase.idle);
      expect(drag.start(slot: 1, pointer: 2, position: Offset.zero), isTrue);
    });

    test('dropping off the board returns the piece', () {
      drag.start(slot: 1, pointer: 1, position: const Offset(160, 600));
      expect(drag.end(pointer: 1, position: const Offset(160, 700)), isFalse);
      expect(drag.phase, DragPhase.returning);
      expect(game.board.isEmpty, isTrue);
    });

    test('a second pointer cannot hijack or start a drag', () {
      final piece = game.tray[0]!;
      drag.start(slot: 0, pointer: 1, position: const Offset(160, 600));
      expect(drag.start(slot: 1, pointer: 2, position: Offset.zero), isFalse);
      drag.move(pointer: 2, position: fingerFor(piece, 0, 0));
      expect(drag.preview.value, isNull);
      expect(drag.end(pointer: 2, position: fingerFor(piece, 0, 0)), isFalse);
      expect(drag.phase, DragPhase.dragging);
      expect(game.board.isEmpty, isTrue);
    });

    test('pointer cancel returns the piece without placing', () {
      final piece = game.tray[0]!;
      drag.start(slot: 0, pointer: 1, position: const Offset(160, 600));
      drag.move(pointer: 1, position: fingerFor(piece, 0, 0));
      drag.cancel(pointer: 1);
      expect(drag.phase, DragPhase.returning);
      expect(game.board.isEmpty, isTrue);
    });

    test('abort (e.g. pause mid-drag) returns the piece without placing', () {
      final piece = game.tray[0]!;
      drag.start(slot: 0, pointer: 1, position: const Offset(160, 600));
      drag.move(pointer: 1, position: fingerFor(piece, 0, 0));
      expect(drag.preview.value?.isValid, isTrue);
      drag.abort();
      expect(drag.phase, DragPhase.returning);
      expect(drag.preview.value, isNull);
      // The pointer lifting later must not place anything.
      expect(drag.end(pointer: 1, position: fingerFor(piece, 0, 0)), isFalse);
      expect(game.board.isEmpty, isTrue);
      drag.abort(); // no-op when not dragging
      expect(drag.phase, DragPhase.returning);
    });

    test('cannot pick up from an empty slot', () {
      game.tryPlace(slot: 0, pieceId: 10, origin: const GridPoint(0, 0));
      expect(drag.start(slot: 0, pointer: 1, position: Offset.zero), isFalse);
      expect(drag.phase, DragPhase.idle);
    });

    test('preview only notifies when the target cell changes', () {
      final piece = game.tray[0]!;
      var changes = 0;
      drag.preview.addListener(() => changes++);
      drag.start(slot: 0, pointer: 1, position: const Offset(160, 600));
      final base = fingerFor(piece, 2, 2);
      drag.move(pointer: 1, position: base);
      final afterFirst = changes;
      drag.move(pointer: 1, position: base + const Offset(5, 5));
      drag.move(pointer: 1, position: base + const Offset(-5, 3));
      expect(changes, afterFirst);
    });
  });
}
