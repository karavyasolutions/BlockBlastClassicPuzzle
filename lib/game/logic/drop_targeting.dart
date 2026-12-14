import 'dart:ui';

import '../models/board.dart';
import '../models/grid_point.dart';
import '../models/jewel_color.dart';
import '../models/piece.dart';
import '../models/piece_shape.dart';
import 'line_clear_service.dart';
import 'placement_validator.dart';

/// Where a dragged piece would land, and what would happen if dropped now.
class DropPreview {
  const DropPreview({
    required this.shape,
    required this.color,
    required this.origin,
    required this.isValid,
    this.lineCells = const {},
  });

  final PieceShape shape;
  final JewelColor color;
  final GridPoint origin;

  /// True when every cell is on the board and empty.
  final bool isValid;

  /// Cells of rows/columns this drop would complete (empty when invalid).
  final Set<GridPoint> lineCells;

  Iterable<GridPoint> get cells => PlacementValidator.cellsAt(shape, origin);

  @override
  bool operator ==(Object other) =>
      other is DropPreview &&
      other.shape == shape &&
      other.color == color &&
      other.origin == origin &&
      other.isValid == isValid;

  @override
  int get hashCode => Object.hash(shape, color, origin, isValid);
}

/// Converts pointer-space geometry into board cells. Pure, so it can be unit
/// tested without widgets.
abstract final class DropTargeting {
  /// Snaps the dragged piece's top-left corner to the nearest board cell.
  /// [pieceTopLeft] and [gridRect] must share one coordinate space.
  static GridPoint snapOrigin({
    required Offset pieceTopLeft,
    required Rect gridRect,
    required Board board,
  }) {
    final cellW = gridRect.width / board.width;
    final cellH = gridRect.height / board.height;
    return GridPoint(
      ((pieceTopLeft.dx - gridRect.left) / cellW).round(),
      ((pieceTopLeft.dy - gridRect.top) / cellH).round(),
    );
  }

  /// Preview for dropping [piece] with its top-left at [pieceTopLeft].
  /// Returns `null` when the snapped piece would hang off the board — that
  /// is treated as "not over the board", so no ghost is shown.
  static DropPreview? preview({
    required Board board,
    required Piece piece,
    required Offset pieceTopLeft,
    required Rect gridRect,
  }) {
    final origin = snapOrigin(
      pieceTopLeft: pieceTopLeft,
      gridRect: gridRect,
      board: board,
    );
    if (!PlacementValidator.isInBounds(board, piece.shape, origin)) {
      return null;
    }
    final valid = PlacementValidator.canPlace(board, piece.shape, origin);
    var lineCells = const <GridPoint>{};
    if (valid) {
      final after = PlacementValidator.place(board, piece, origin);
      lineCells = LineClearService.findCompleted(after).cells(after);
    }
    return DropPreview(
      shape: piece.shape,
      color: piece.color,
      origin: origin,
      isValid: valid,
      lineCells: lineCells,
    );
  }
}
