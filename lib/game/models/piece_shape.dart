import 'grid_point.dart';

/// Generation size bucket used later by the weighted piece generator.
enum SizeGroup { small, medium, large }

/// A fixed (non-rotatable) piece shape defined by relative cell offsets.
///
/// Cells are normalised so the minimum x and minimum y are both 0.
class PieceShape {
  PieceShape({
    required this.id,
    required this.name,
    required List<GridPoint> cells,
    required this.sizeGroup,
    String? family,
  }) : family = family ?? id,
       cells = List.unmodifiable(cells),
       width = cells.map((c) => c.x).reduce(_max) + 1,
       height = cells.map((c) => c.y).reduce(_max) + 1;

  /// Builds a shape from an ASCII pattern, where `#` marks a block, e.g.
  /// `['#.', '##']`. Keeps the catalogue readable and easy to verify.
  factory PieceShape.fromPattern({
    required String id,
    required String name,
    required List<String> pattern,
    required SizeGroup sizeGroup,
    String? family,
  }) {
    final cells = <GridPoint>[];
    for (var y = 0; y < pattern.length; y++) {
      for (var x = 0; x < pattern[y].length; x++) {
        if (pattern[y][x] == '#') cells.add(GridPoint(x, y));
      }
    }
    return PieceShape(
      id: id,
      name: name,
      cells: cells,
      sizeGroup: sizeGroup,
      family: family,
    );
  }

  /// Stable identifier, safe to persist in save files.
  final String id;
  final String name;

  /// Shapes that are the same piece in a different direction share a
  /// family (e.g. all four T directions are family `t`). The generator
  /// picks a family first, so adding directions doesn't flood the tray.
  final String family;
  final List<GridPoint> cells;
  final SizeGroup sizeGroup;

  /// Bounding-box size in cells.
  final int width;
  final int height;

  int get blockCount => cells.length;

  static int _max(int a, int b) => a > b ? a : b;

  @override
  String toString() => 'PieceShape($id)';
}
