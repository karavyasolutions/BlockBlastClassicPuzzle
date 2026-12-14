import '../models/board.dart';
import '../models/grid_point.dart';
import '../models/piece.dart';
import '../models/piece_shape.dart';

/// Pure placement rules. A shape fits at `origin` when every relative cell
/// `(dx, dy)` maps to an in-bounds, empty board cell `(x + dx, y + dy)`.
abstract final class PlacementValidator {
  /// Absolute board cells a shape would cover at [origin].
  static Iterable<GridPoint> cellsAt(PieceShape shape, GridPoint origin) =>
      shape.cells.map((c) => c + origin);

  /// Whether every cell of [shape] at [origin] is inside [board].
  static bool isInBounds(Board board, PieceShape shape, GridPoint origin) =>
      cellsAt(shape, origin).every((p) => board.inBounds(p.x, p.y));

  static bool canPlace(Board board, PieceShape shape, GridPoint origin) =>
      cellsAt(
        shape,
        origin,
      ).every((p) => board.inBounds(p.x, p.y) && !board.isOccupied(p.x, p.y));

  /// Places all cells of [piece] atomically. Throws [StateError] if the move
  /// is not legal, so callers can never partially apply a placement.
  static Board place(Board board, Piece piece, GridPoint origin) {
    if (!canPlace(board, piece.shape, origin)) {
      throw StateError('$piece cannot be placed at $origin.');
    }
    return board.withCells({
      for (final p in cellsAt(piece.shape, origin)) p: piece.color,
    });
  }

  /// Whether [shape] fits anywhere on [board].
  static bool fitsAnywhere(Board board, PieceShape shape) {
    for (var y = 0; y <= board.height - shape.height; y++) {
      for (var x = 0; x <= board.width - shape.width; x++) {
        if (canPlace(board, shape, GridPoint(x, y))) return true;
      }
    }
    return false;
  }
}
