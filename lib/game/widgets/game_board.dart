import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/drop_targeting.dart';
import '../models/board.dart';
import '../rendering/board_painter.dart';
import '../rendering/ghost_painter.dart';
import '../rendering/block_theme.dart';

/// Responsive square board: takes the largest square that fits the parent's
/// constraints and computes cell size from it (no hard-coded coordinates).
///
/// The drop ghost is drawn on a separate layer so pointer moves never force
/// the board itself to repaint.
class GameBoard extends StatelessWidget {
  const GameBoard({
    super.key,
    required this.board,
    this.preview,
    this.paintKey,
    this.palette,
  });

  final Board board;

  /// Ghost preview to draw; `null` or never-notifying for no preview.
  final ValueListenable<DropPreview?>? preview;

  /// Key attached to the board's paint box, used to map pointer positions
  /// into board coordinates (see [BoardPainter.gridRect]).
  final GlobalKey? paintKey;

  /// Block theme; defaults to the app's active theme ([BlockThemeScope]).
  final BlockTheme? palette;

  @override
  Widget build(BuildContext context) {
    final palette = this.palette ?? BlockThemeScope.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = constraints.biggest.shortestSide;
        final boardLayer = RepaintBoundary(
          child: CustomPaint(
            key: paintKey,
            size: Size.square(side),
            painter: BoardPainter(board: board, palette: palette),
          ),
        );
        final preview = this.preview;
        return Center(
          child: Semantics(
            label: 'Game board, ${board.width} by ${board.height}',
            child: preview == null
                ? boardLayer
                : Stack(
                    children: [
                      boardLayer,
                      Positioned.fill(
                        child: RepaintBoundary(
                          child: ValueListenableBuilder<DropPreview?>(
                            valueListenable: preview,
                            builder: (context, value, _) => CustomPaint(
                              painter: GhostPainter(
                                preview: value,
                                boardWidth: board.width,
                                boardHeight: board.height,
                                palette: palette,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        );
      },
    );
  }
}
