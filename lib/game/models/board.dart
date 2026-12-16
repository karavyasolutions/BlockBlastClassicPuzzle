import 'grid_point.dart';
import 'jewel_color.dart';

/// Immutable game board. Each cell is either empty (`null`) or holds the
/// jewel colour of the block occupying it.
///
/// Width and height are parameters (8×8 for Classic) so other board sizes can
/// reuse the same model later.
class Board {
  Board._(this.width, this.height, List<JewelColor?> cells)
    : _cells = List.unmodifiable(cells);

  factory Board.empty({int width = standardSize, int height = standardSize}) {
    if (width <= 0 || height <= 0) {
      throw ArgumentError('Board dimensions must be positive.');
    }
    return Board._(width, height, List.filled(width * height, null));
  }

  static const int standardSize = 8;

  final int width;
  final int height;
  final List<JewelColor?> _cells;

  bool inBounds(int x, int y) => x >= 0 && y >= 0 && x < width && y < height;

  /// Colour at (x, y), or `null` when empty. Throws if out of bounds.
  JewelColor? cellAt(int x, int y) {
    if (!inBounds(x, y)) {
      throw RangeError('Cell ($x,$y) is outside the ${width}x$height board.');
    }
    return _cells[y * width + x];
  }

  bool isOccupied(int x, int y) => cellAt(x, y) != null;

  int get occupiedCount => _cells.where((c) => c != null).length;

  int get cellCount => _cells.length;

  bool get isEmpty => occupiedCount == 0;

  /// Fraction of cells occupied, 0.0–1.0 (used by the generator later).
  double get occupancy => occupiedCount / cellCount;

  /// Returns a new board with the given cells set (or cleared with `null`).
  Board withCells(Map<GridPoint, JewelColor?> changes) {
    final next = List<JewelColor?>.of(_cells);
    changes.forEach((p, color) {
      if (!inBounds(p.x, p.y)) {
        throw RangeError('Cell $p is outside the ${width}x$height board.');
      }
      next[p.y * width + p.x] = color;
    });
    return Board._(width, height, next);
  }
}
