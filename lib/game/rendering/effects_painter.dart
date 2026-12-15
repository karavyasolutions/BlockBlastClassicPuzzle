import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/theme/game_colors.dart';
import '../logic/turn_resolver.dart';
import '../models/grid_point.dart';
import 'block_painting.dart';
import 'board_painter.dart';
import 'block_theme.dart';

/// Line-clear animation drawn above the board.
///
/// The model has already removed the cleared blocks; this painter re-draws
/// them from [PlacementOutcome.clearedCells] and animates them away:
///   1. a single soft flash (one pulse, well under 3 Hz),
///   2. blocks shrink and fade in a wave from each line's centre outward,
///   3. sparkles (skipped with reduced effects; more for big clears).
class ClearEffectPainter extends CustomPainter {
  ClearEffectPainter({
    required this.outcome,
    required this.progress,
    required this.boardWidth,
    required this.boardHeight,
    required this.palette,
    required this.reduceEffects,
    required this.bigClear,
  }) : super(repaint: progress);

  /// Fraction of the clear animation (0–1) at which block removal ends.
  static const double clearPortion = 0.5;

  final PlacementOutcome outcome;
  final Animation<double> progress;
  final int boardWidth;
  final int boardHeight;
  final BlockTheme palette;
  final bool reduceEffects;
  final bool bigClear;

  @override
  void paint(Canvas canvas, Size size) {
    final t = (progress.value / clearPortion).clamp(0.0, 1.0);
    if (t >= 1) return;
    final grid = BoardPainter.gridRect(size);
    final cellW = grid.width / boardWidth;
    final cellH = grid.height / boardHeight;
    final rows = outcome.lines.rows.toSet();
    final columns = outcome.lines.columns.toSet();

    // Flash: one pulse over the first 30%.
    final flash = reduceEffects || t > 0.3 ? 0.0 : math.sin(math.pi * t / 0.3);

    outcome.clearedCells.forEach((p, color) {
      final cell = Rect.fromLTWH(
        grid.left + p.x * cellW,
        grid.top + p.y * cellH,
        cellW,
        cellH,
      );
      final cellT = reduceEffects
          ? Curves.easeOut.transform(t)
          : _cellProgress(t, _waveDistance(p, rows, columns));
      if (cellT >= 1) return;

      final scale = reduceEffects
          ? 1.0
          : 1 - 0.7 * Curves.easeIn.transform(cellT);
      final opacity = 1 - cellT;
      final drawRect = Rect.fromCenter(
        center: cell.center,
        width: cell.width * scale,
        height: cell.height * scale,
      );
      BlockPainting.paintThemedBlock(
        canvas,
        drawRect,
        palette,
        color,
        opacity: opacity,
      );
      if (flash > 0) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            drawRect.deflate(drawRect.shortestSide * BlockPainting.gapFraction),
            Radius.circular(drawRect.shortestSide * 0.2),
          ),
          Paint()..color = Colors.white.withValues(alpha: 0.75 * flash),
        );
      }
      if (!reduceEffects && cellT > 0) {
        _paintSparkles(canvas, p, cell, cellT);
      }
    });
  }

  /// 0 at a line's centre, 1 at its ends. Cells at a row/column crossing
  /// use whichever is closer to its line's centre.
  double _waveDistance(GridPoint p, Set<int> rows, Set<int> columns) {
    final halfW = (boardWidth - 1) / 2;
    final halfH = (boardHeight - 1) / 2;
    var d = 1.0;
    if (rows.contains(p.y)) d = math.min(d, (p.x - halfW).abs() / halfW);
    if (columns.contains(p.x)) d = math.min(d, (p.y - halfH).abs() / halfH);
    return d;
  }

  /// Wave timing: centre cells start at 25%, outer cells at 60%; each takes
  /// 40% of the clear portion.
  static double _cellProgress(double t, double distance) {
    final start = 0.25 + distance * 0.35;
    return ((t - start) / 0.4).clamp(0.0, 1.0);
  }

  void _paintSparkles(Canvas canvas, GridPoint p, Rect cell, double cellT) {
    final count = bigClear ? 4 : 2;
    final reach = cell.shortestSide * (bigClear ? 1.3 : 0.8);
    final travel = Curves.easeOut.transform(cellT);
    final paint = Paint()
      ..color = (bigClear ? GameColors.topaz : GameColors.lineGlow).withValues(
        alpha: 1 - cellT,
      );
    for (var i = 0; i < count; i++) {
      // Deterministic per-cell angle so effects are stable across frames.
      final seed = (p.x * 73 + p.y * 151 + i * 37) % 360;
      final angle = (seed + i * 360 / count) * math.pi / 180;
      final center =
          cell.center +
          Offset(math.cos(angle), math.sin(angle)) * reach * travel;
      _star(
        canvas,
        center,
        cell.shortestSide * 0.16 * (1 - cellT * 0.6),
        paint,
      );
    }
  }

  static void _star(Canvas canvas, Offset c, double r, Paint paint) {
    final inner = r * 0.38;
    final path = Path();
    for (var i = 0; i < 8; i++) {
      final radius = i.isEven ? r : inner;
      final a = -math.pi / 2 + i * math.pi / 4;
      final pt = c + Offset(math.cos(a), math.sin(a)) * radius;
      i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(ClearEffectPainter oldDelegate) =>
      oldDelegate.outcome != outcome ||
      oldDelegate.progress != progress ||
      oldDelegate.reduceEffects != reduceEffects ||
      oldDelegate.palette != palette;
}
