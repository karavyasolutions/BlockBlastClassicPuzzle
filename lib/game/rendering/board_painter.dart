import 'package:material_ui/material_ui.dart';

import '../../app/theme/game_colors.dart';
import '../models/board.dart';
import 'block_painting.dart';

/// Paints the board panel, empty slots and placed blocks.
///
/// The painter is given the full square size; the grid sits inside
/// [paddingFraction] of padding so the panel has a rounded frame.
class BoardPainter extends CustomPainter {
  BoardPainter({required this.board, required this.palette});

  static const double paddingFraction = 0.03;

  final Board board;
  final JewelPalette palette;

  /// Grid area (excluding frame padding) for a painter of [size]. Exposed so
  /// drag/drop code can map pointer positions to cells with the same geometry.
  static Rect gridRect(Size size) =>
      (Offset.zero & size).deflate(size.shortestSide * paddingFraction);

  @override
  void paint(Canvas canvas, Size size) {
    final panel = Offset.zero & size;
    canvas.drawRRect(
      RRect.fromRectAndRadius(panel, Radius.circular(size.shortestSide * 0.05)),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF26306A), GameColors.board],
        ).createShader(panel),
    );

    final grid = gridRect(size);
    final cellW = grid.width / board.width;
    final cellH = grid.height / board.height;

    for (var y = 0; y < board.height; y++) {
      for (var x = 0; x < board.width; x++) {
        final cell = Rect.fromLTWH(
          grid.left + x * cellW,
          grid.top + y * cellH,
          cellW,
          cellH,
        );
        final color = board.cellAt(x, y);
        if (color == null) {
          BlockPainting.paintEmptySlot(canvas, cell);
        } else {
          BlockPainting.paintBlock(canvas, cell, palette[color]);
        }
      }
    }
  }

  @override
  bool shouldRepaint(BoardPainter oldDelegate) =>
      !identical(oldDelegate.board, board) || oldDelegate.palette != palette;
}
