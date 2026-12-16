import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/board.dart';
import 'block_painting.dart';
import 'block_theme.dart';

/// Paints the board panel, empty slots and placed blocks.
///
/// The painter is given the full square size; the grid sits inside
/// [paddingFraction] of padding so the panel has a rounded frame.
class BoardPainter extends CustomPainter {
  BoardPainter({required this.board, required this.palette});

  static const double paddingFraction = 0.03;

  final Board board;
  final BlockTheme palette;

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
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [palette.boardTop, palette.boardBottom],
        ).createShader(panel),
    );

    _paintDecor(canvas, panel);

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
          BlockPainting.paintEmptySlot(canvas, cell, color: palette.emptySlot);
        } else {
          BlockPainting.paintThemedBlock(canvas, cell, palette, color);
        }
      }
    }
  }

  /// Fixed (not random per frame) positions as fractions of the panel:
  /// (x, y, size).
  static final List<(double, double, double)> _spots = () {
    final r = math.Random(7);
    return [
      for (var i = 0; i < 46; i++)
        (r.nextDouble(), r.nextDouble(), r.nextDouble()),
    ];
  }();

  void _paintDecor(Canvas canvas, Rect panel) {
    final side = panel.shortestSide;
    switch (palette.decor) {
      case BoardDecor.none:
        return;
      case BoardDecor.stars:
        for (final (i, (x, y, s)) in _spots.indexed) {
          final c = Offset(
            panel.left + x * panel.width,
            panel.top + y * panel.height,
          );
          if (i % 8 == 0) {
            canvas.drawPath(
              BlockPainting.sparklePath(c, side * (0.012 + s * 0.014)),
              Paint()..color = Colors.white.withValues(alpha: 0.75),
            );
          } else {
            canvas.drawCircle(
              c,
              side * (0.0025 + s * 0.004),
              Paint()..color = Colors.white.withValues(alpha: 0.35 + s * 0.5),
            );
          }
        }
      case BoardDecor.bubbles:
        for (final (i, (x, y, s)) in _spots.indexed) {
          if (i.isOdd) continue;
          final c = Offset(
            panel.left + x * panel.width,
            panel.top + y * panel.height,
          );
          final radius = side * (0.012 + s * 0.03);
          canvas.drawCircle(
            c,
            radius,
            Paint()..color = Colors.white.withValues(alpha: 0.07),
          );
          canvas.drawCircle(
            c,
            radius,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = side * 0.004
              ..color = Colors.white.withValues(alpha: 0.3),
          );
        }
    }
  }

  @override
  bool shouldRepaint(BoardPainter oldDelegate) =>
      !identical(oldDelegate.board, board) || oldDelegate.palette != palette;
}
