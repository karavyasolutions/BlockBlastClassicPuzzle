import 'package:jewel_lines/game/models/board.dart';
import 'package:jewel_lines/game/models/grid_point.dart';
import 'package:jewel_lines/game/models/jewel_color.dart';

/// Builds an 8×8 board from up to 8 strings: '#' occupied, '.' empty.
Board boardFrom(List<String> rows) => Board.empty().withCells({
  for (var y = 0; y < rows.length; y++)
    for (var x = 0; x < rows[y].length; x++)
      if (rows[y][x] == '#') GridPoint(x, y): JewelColor.sapphire,
});

/// Only tiny pieces fit: dominoes horizontally at (0,0) (clears nothing) or
/// vertically at (1,0) (completes row 1 and column 1), the single box, and
/// the 3-block top-right corner over (0,0)–(1,1). No line of 3 or bigger
/// piece fits.
Board onlyDominoFits() => boardFrom([
  '..#.####',
  '#.######',
  '##.#####',
  '###.####',
  '####.###',
  '.####.##',
  '######.#',
  '#######.',
]);
