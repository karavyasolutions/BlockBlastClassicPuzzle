import 'package:material_ui/material_ui.dart';

import '../../app/theme/game_colors.dart';
import '../models/piece.dart';
import '../rendering/piece_painter.dart';

/// Renders a single piece at a given cell size.
class PieceView extends StatelessWidget {
  const PieceView({
    super.key,
    required this.piece,
    required this.cellSize,
    this.palette = JewelPalette.jewel,
    this.opacity = 1,
  });

  final Piece piece;
  final double cellSize;
  final JewelPalette palette;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    final shape = piece.shape;
    return CustomPaint(
      size: Size(shape.width * cellSize, shape.height * cellSize),
      painter: PiecePainter(
        shape: shape,
        color: palette[piece.color],
        opacity: opacity,
      ),
    );
  }
}
