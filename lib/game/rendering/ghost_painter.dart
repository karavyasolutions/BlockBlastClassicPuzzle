import 'package:material_ui/material_ui.dart';

import '../../app/theme/game_colors.dart';
import '../logic/drop_targeting.dart';
import 'block_painting.dart';
import 'board_painter.dart';

/// Separate layer above the board: drop ghost and "line ready" highlight.
/// Repaints only when the preview target changes.
class GhostPainter extends CustomPainter {
  GhostPainter({
    required this.preview,
    required this.boardWidth,
    required this.boardHeight,
    required this.palette,
  });

  final DropPreview? preview;
  final int boardWidth;
  final int boardHeight;
  final JewelPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final preview = this.preview;
    if (preview == null) return;
    final grid = BoardPainter.gridRect(size);
    final cellW = grid.width / boardWidth;
    final cellH = grid.height / boardHeight;
    Rect cellRect(int x, int y) => Rect.fromLTWH(
      grid.left + x * cellW,
      grid.top + y * cellH,
      cellW,
      cellH,
    );

    if (preview.isValid) {
      for (final p in preview.cells) {
        BlockPainting.paintBlock(
          canvas,
          cellRect(p.x, p.y),
          palette[preview.color],
          opacity: 0.5,
        );
      }
      // Highlight every cell of lines this drop would complete.
      for (final p in preview.lineCells) {
        BlockPainting.paintLineGlow(canvas, cellRect(p.x, p.y));
      }
    } else {
      for (final p in preview.cells) {
        BlockPainting.paintInvalidCell(canvas, cellRect(p.x, p.y));
      }
    }
  }

  @override
  bool shouldRepaint(GhostPainter oldDelegate) =>
      oldDelegate.preview != preview ||
      oldDelegate.boardWidth != boardWidth ||
      oldDelegate.boardHeight != boardHeight ||
      oldDelegate.palette != palette;
}
