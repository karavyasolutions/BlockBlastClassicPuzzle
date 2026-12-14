import 'package:material_ui/material_ui.dart';

import '../models/piece_shape.dart';
import 'block_painting.dart';

/// Paints a piece shape with square cells of `size.width / shape.width`.
class PiecePainter extends CustomPainter {
  PiecePainter({required this.shape, required this.color, this.opacity = 1});

  final PieceShape shape;
  final Color color;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / shape.width;
    for (final p in shape.cells) {
      BlockPainting.paintBlock(
        canvas,
        Rect.fromLTWH(p.x * cell, p.y * cell, cell, cell),
        color,
        opacity: opacity,
      );
    }
  }

  @override
  bool shouldRepaint(PiecePainter oldDelegate) =>
      oldDelegate.shape != shape ||
      oldDelegate.color != color ||
      oldDelegate.opacity != opacity;
}
