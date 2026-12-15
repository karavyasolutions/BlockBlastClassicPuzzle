import 'package:material_ui/material_ui.dart';

import '../models/piece.dart';
import '../rendering/piece_painter.dart';
import '../rendering/block_theme.dart';

/// Renders a single piece at a given cell size.
class PieceView extends StatelessWidget {
  const PieceView({
    super.key,
    required this.piece,
    required this.cellSize,
    this.palette,
    this.opacity = 1,
  });

  final Piece piece;
  final double cellSize;

  /// Block theme; defaults to the app's active theme ([BlockThemeScope]).
  final BlockTheme? palette;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    final shape = piece.shape;
    return CustomPaint(
      size: Size(shape.width * cellSize, shape.height * cellSize),
      painter: PiecePainter(
        shape: shape,
        color: piece.color,
        theme: palette ?? BlockThemeScope.of(context),
        opacity: opacity,
      ),
    );
  }
}
