import '../models/board.dart';
import '../models/grid_point.dart';

/// Completely filled rows and columns of a board.
class CompletedLines {
  const CompletedLines({required this.rows, required this.columns});

  static const none = CompletedLines(rows: [], columns: []);

  final List<int> rows;
  final List<int> columns;

  int get count => rows.length + columns.length;
  bool get isEmpty => count == 0;

  /// Union of all cells in the completed lines; a cell where a row and a
  /// column cross appears once.
  Set<GridPoint> cells(Board board) => {
    for (final y in rows)
      for (var x = 0; x < board.width; x++) GridPoint(x, y),
    for (final x in columns)
      for (var y = 0; y < board.height; y++) GridPoint(x, y),
  };
}

/// Finds and clears completed lines.
abstract final class LineClearService {
  static CompletedLines findCompleted(Board board) {
    bool rowFull(int y) {
      for (var x = 0; x < board.width; x++) {
        if (!board.isOccupied(x, y)) return false;
      }
      return true;
    }

    bool columnFull(int x) {
      for (var y = 0; y < board.height; y++) {
        if (!board.isOccupied(x, y)) return false;
      }
      return true;
    }

    final rows = [
      for (var y = 0; y < board.height; y++)
        if (rowFull(y)) y,
    ];
    final columns = [
      for (var x = 0; x < board.width; x++)
        if (columnFull(x)) x,
    ];
    if (rows.isEmpty && columns.isEmpty) return CompletedLines.none;
    return CompletedLines(rows: rows, columns: columns);
  }

  /// Clears the union of all cells in [lines] in one operation, so cells
  /// where rows and columns cross are removed exactly once.
  static Board clear(Board board, CompletedLines lines) {
    if (lines.isEmpty) return board;
    return board.withCells({for (final p in lines.cells(board)) p: null});
  }
}
