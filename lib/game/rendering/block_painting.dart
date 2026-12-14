import 'package:material_ui/material_ui.dart';

import '../../app/theme/game_colors.dart';

/// Shared vector drawing for jewel blocks and empty slots, used by the board,
/// tray pieces and (later) drag previews so they always look identical.
abstract final class BlockPainting {
  /// Gap between neighbouring blocks, as a fraction of the cell size.
  static const double gapFraction = 0.05;

  /// Draws a glossy jewel block filling [cell] (minus a small gap).
  static void paintBlock(
    Canvas canvas,
    Rect cell,
    Color color, {
    double opacity = 1,
  }) {
    final side = cell.shortestSide;
    final rect = cell.deflate(side * gapFraction);
    final radius = Radius.circular(side * 0.2);
    final body = RRect.fromRectAndRadius(rect, radius);

    Color a(Color c) => c.withValues(alpha: c.a * opacity);

    // Body: light top → slightly deeper bottom.
    canvas.drawRRect(
      body,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            a(Color.lerp(color, Colors.white, 0.22)!),
            a(Color.lerp(color, Colors.black, 0.14)!),
          ],
        ).createShader(rect),
    );

    // Inner facet: gives the "cut jewel" bevel look.
    final facet = rect.deflate(side * 0.16);
    canvas.drawRRect(
      RRect.fromRectAndRadius(facet, Radius.circular(side * 0.12)),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [a(Color.lerp(color, Colors.white, 0.35)!), a(color)],
        ).createShader(facet),
    );

    // Gloss highlight, top-left.
    final gloss = Rect.fromLTWH(
      rect.left + side * 0.14,
      rect.top + side * 0.1,
      side * 0.32,
      side * 0.16,
    );
    canvas.drawOval(
      gloss,
      Paint()..color = Colors.white.withValues(alpha: 0.55 * opacity),
    );

    // Friendly navy outline.
    canvas.drawRRect(
      body.deflate(side * 0.02),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = side * 0.045
        ..color = GameColors.outlineNavy.withValues(alpha: 0.85 * opacity),
    );
  }

  /// Soft glow over a cell that belongs to a line about to be completed.
  static void paintLineGlow(Canvas canvas, Rect cell) {
    final side = cell.shortestSide;
    final rrect = RRect.fromRectAndRadius(
      cell.deflate(side * gapFraction),
      Radius.circular(side * 0.2),
    );
    canvas.drawRRect(
      rrect,
      Paint()..color = GameColors.lineGlow.withValues(alpha: 0.38),
    );
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = side * 0.07
        ..color = GameColors.lineGlow.withValues(alpha: 0.9),
    );
  }

  /// Red treatment for cells of a drop that is not allowed.
  static void paintInvalidCell(Canvas canvas, Rect cell) {
    final side = cell.shortestSide;
    final rrect = RRect.fromRectAndRadius(
      cell.deflate(side * gapFraction),
      Radius.circular(side * 0.2),
    );
    canvas.drawRRect(
      rrect,
      Paint()..color = GameColors.invalid.withValues(alpha: 0.4),
    );
    canvas.drawRRect(
      rrect.deflate(side * 0.03),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = side * 0.06
        ..color = GameColors.invalid.withValues(alpha: 0.95),
    );
  }

  /// Draws an empty board slot.
  static void paintEmptySlot(Canvas canvas, Rect cell) {
    final side = cell.shortestSide;
    final rect = cell.deflate(side * gapFraction);
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(side * 0.2));
    canvas.drawRRect(rrect, Paint()..color = GameColors.emptySlot);
    // Subtle top inner shadow so slots read as recessed.
    canvas.drawRRect(
      rrect.deflate(side * 0.03),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = side * 0.04
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withValues(alpha: 0.28),
            Colors.white.withValues(alpha: 0.06),
          ],
        ).createShader(rect),
    );
  }
}
