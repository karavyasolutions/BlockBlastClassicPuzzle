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

/// Line detection. Clearing and scoring are added in Phase 3.
abstract final class LineClearService {
  static CompletedLines findCompleted(Board board) {
    final rows = <int>[
      for (var y = 0; y < board.height; y++)
        if (List.generate(
          board.width,
          (x) => x,
        ).every((x) => board.isOccupied(x, y)))
          y,
    ];
    final columns = <int>[
      for (var x = 0; x < board.width; x++)
        if (List.generate(
          board.height,
          (y) => y,
        ).every((y) => board.isOccupied(x, y)))
          x,
    ];
    if (rows.isEmpty && columns.isEmpty) return CompletedLines.none;
    return CompletedLines(rows: rows, columns: columns);
  }
}
