import 'dart:math';

import 'package:flutter/foundation.dart';

import '../logic/placement_validator.dart';
import '../models/board.dart';
import '../models/grid_point.dart';
import '../models/jewel_color.dart';
import '../models/piece.dart';
import '../models/piece_catalogue.dart';

/// Source of truth for the running game. Widgets render this state and
/// forward user actions; they never change the board directly.
///
/// Phase 2 scope: placement and tray bookkeeping. Line clears and scoring
/// arrive in Phase 3; the fair generator and game over in Phase 4.
class GameController extends ChangeNotifier {
  GameController({Random? random, Board? board, List<Piece?>? tray})
    : _random = random ?? Random(),
      _board = board ?? Board.empty() {
    if (tray != null) {
      if (tray.length != trayCapacity) {
        throw ArgumentError('Tray must have $trayCapacity slots.');
      }
      _tray = List.of(tray);
      _nextPieceId = tray.whereType<Piece>().fold(
        0,
        (m, p) => max(m, p.id + 1),
      );
    } else {
      _tray = _dealTray();
    }
  }

  static const int trayCapacity = 3;

  final Random _random;
  Board _board;
  late List<Piece?> _tray;
  int _nextPieceId = 0;

  Board get board => _board;

  /// Three slots; `null` marks a piece that has already been used.
  List<Piece?> get tray => List.unmodifiable(_tray);

  /// Places the piece in tray [slot] at board [origin].
  ///
  /// Revalidates the move (the drag preview is never trusted) and requires
  /// [pieceId] to match the slot's current piece, so a stale or repeated
  /// drop can never place the same piece twice. Returns whether it placed.
  bool tryPlace({
    required int slot,
    required int pieceId,
    required GridPoint origin,
  }) {
    if (slot < 0 || slot >= trayCapacity) return false;
    final piece = _tray[slot];
    if (piece == null || piece.id != pieceId) return false;
    if (!PlacementValidator.canPlace(_board, piece.shape, origin)) {
      return false;
    }

    _board = PlacementValidator.place(_board, piece, origin);
    _tray[slot] = null;
    if (_tray.every((p) => p == null)) _tray = _dealTray();
    notifyListeners();
    return true;
  }

  // Temporary plain-random dealer; replaced by the fair, weighted
  // PieceGenerator in Phase 4.
  List<Piece?> _dealTray() => List.generate(
    trayCapacity,
    (_) => Piece(
      id: _nextPieceId++,
      shape: PieceCatalogue.all[_random.nextInt(PieceCatalogue.all.length)],
      color: JewelColor.values[_random.nextInt(JewelColor.values.length)],
    ),
  );

  // ---- Development helpers (used by the debug menu only) ----

  void debugDealNewTray() {
    _tray = _dealTray();
    notifyListeners();
  }

  void debugSetBoard(Board board) {
    _board = board;
    notifyListeners();
  }

  Random get debugRandom => _random;
}
