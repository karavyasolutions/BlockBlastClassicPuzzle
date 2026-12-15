import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/theme/game_colors.dart';
import '../models/jewel_color.dart';
import 'block_theme.dart';

/// Shared vector drawing for jewel blocks and empty slots, used by the board,
/// tray pieces and (later) drag previews so they always look identical.
abstract final class BlockPainting {
  /// Gap between neighbouring blocks, as a fraction of the cell size.
  static const double gapFraction = 0.05;

  /// Draws a block of [theme] for [jewel] — style, colour and (in
  /// colour-blind mode) symbol all come from the theme.
  static void paintThemedBlock(
    Canvas canvas,
    Rect cell,
    BlockTheme theme,
    JewelColor jewel, {
    double opacity = 1,
  }) {
    paintBlock(
      canvas,
      cell,
      theme[jewel],
      opacity: opacity,
      style: theme.style,
      outline: theme.outline,
      symbol: theme.showSymbols ? jewel : null,
    );
  }

  /// Draws one block filling [cell] (minus a small gap).
  static void paintBlock(
    Canvas canvas,
    Rect cell,
    Color color, {
    double opacity = 1,
    BlockStyle style = BlockStyle.jewel,
    Color outline = GameColors.outlineNavy,
    JewelColor? symbol,
  }) {
    final side = cell.shortestSide;
    final rect = cell.deflate(side * gapFraction);
    switch (style) {
      case BlockStyle.jewel:
        _jewel(canvas, rect, side, color, outline, opacity);
      case BlockStyle.candy:
        _candy(canvas, rect, side, color, opacity);
      case BlockStyle.wood:
        _wood(canvas, rect, side, color, outline, opacity);
      case BlockStyle.neon:
        _neon(canvas, rect, side, color, opacity);
    }
    if (symbol != null) _symbol(canvas, rect, side, symbol, opacity);
  }

  static Color _a(Color c, double opacity) =>
      c.withValues(alpha: c.a * opacity);

  static void _jewel(
    Canvas canvas,
    Rect rect,
    double side,
    Color color,
    Color outline,
    double opacity,
  ) {
    final body = RRect.fromRectAndRadius(rect, Radius.circular(side * 0.2));
    // Body: light top → slightly deeper bottom.
    canvas.drawRRect(
      body,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            _a(Color.lerp(color, Colors.white, 0.22)!, opacity),
            _a(Color.lerp(color, Colors.black, 0.14)!, opacity),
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
          colors: [
            _a(Color.lerp(color, Colors.white, 0.35)!, opacity),
            _a(color, opacity),
          ],
        ).createShader(facet),
    );
    _gloss(canvas, rect, side, opacity);
    _outline(canvas, body, side, outline, opacity);
  }

  static void _candy(
    Canvas canvas,
    Rect rect,
    double side,
    Color color,
    double opacity,
  ) {
    final body = RRect.fromRectAndRadius(rect, Radius.circular(side * 0.32));
    canvas.drawRRect(
      body,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.3, -0.4),
          radius: 1.0,
          colors: [
            _a(Color.lerp(color, Colors.white, 0.45)!, opacity),
            _a(color, opacity),
            _a(Color.lerp(color, Colors.black, 0.08)!, opacity),
          ],
          stops: const [0, 0.55, 1],
        ).createShader(rect),
    );
    // Candy stripes.
    canvas.save();
    canvas.clipRRect(body);
    final stripe = Paint()
      ..color = Colors.white.withValues(alpha: 0.22 * opacity)
      ..strokeWidth = side * 0.1;
    for (var k = -2; k <= 2; k++) {
      final x = rect.center.dx + k * side * 0.32;
      canvas.drawLine(
        Offset(x - side, rect.bottom),
        Offset(x + side * 0.2, rect.top - side * 0.2),
        stripe,
      );
    }
    canvas.restore();
    _gloss(canvas, rect, side, opacity, strength: 0.75);
    _outline(
      canvas,
      body,
      side,
      Color.lerp(color, Colors.black, 0.35)!,
      opacity,
    );
  }

  static void _wood(
    Canvas canvas,
    Rect rect,
    double side,
    Color color,
    Color outline,
    double opacity,
  ) {
    final body = RRect.fromRectAndRadius(rect, Radius.circular(side * 0.14));
    canvas.drawRRect(
      body,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            _a(Color.lerp(color, Colors.white, 0.12)!, opacity),
            _a(Color.lerp(color, const Color(0xFF5A3415), 0.18)!, opacity),
          ],
        ).createShader(rect),
    );
    // Wood grain: gentle curved lines.
    canvas.save();
    canvas.clipRRect(body);
    final grain = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = side * 0.035
      ..color = _a(Color.lerp(color, Colors.black, 0.3)!, 0.45 * opacity);
    for (var k = 1; k <= 3; k++) {
      final y = rect.top + rect.height * k / 4;
      final path = Path()
        ..moveTo(rect.left, y)
        ..quadraticBezierTo(
          rect.center.dx,
          y + (k.isEven ? 1 : -1) * side * 0.1,
          rect.right,
          y,
        );
      canvas.drawPath(path, grain);
    }
    canvas.restore();
    _outline(canvas, body, side, outline, opacity);
  }

  static void _neon(
    Canvas canvas,
    Rect rect,
    double side,
    Color color,
    double opacity,
  ) {
    final body = RRect.fromRectAndRadius(rect, Radius.circular(side * 0.22));
    // Dark glass tile with a soft coloured inner glow.
    canvas.drawRRect(
      body,
      Paint()
        ..shader = RadialGradient(
          colors: [
            _a(Color.lerp(color, Colors.black, 0.45)!, opacity),
            _a(Color.lerp(color, Colors.black, 0.78)!, opacity),
          ],
        ).createShader(rect),
    );
    // Glowing tube outline.
    canvas.drawRRect(
      body.deflate(side * 0.05),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = side * 0.14
        ..color = _a(color, 0.35 * opacity)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, side * 0.06),
    );
    canvas.drawRRect(
      body.deflate(side * 0.05),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = side * 0.06
        ..color = _a(Color.lerp(color, Colors.white, 0.25)!, opacity),
    );
  }

  static void _gloss(
    Canvas canvas,
    Rect rect,
    double side,
    double opacity, {
    double strength = 0.55,
  }) {
    canvas.drawOval(
      Rect.fromLTWH(
        rect.left + side * 0.14,
        rect.top + side * 0.1,
        side * 0.32,
        side * 0.16,
      ),
      Paint()..color = Colors.white.withValues(alpha: strength * opacity),
    );
  }

  static void _outline(
    Canvas canvas,
    RRect body,
    double side,
    Color outline,
    double opacity,
  ) {
    canvas.drawRRect(
      body.deflate(side * 0.02),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = side * 0.045
        ..color = outline.withValues(alpha: 0.85 * opacity),
    );
  }

  /// Colour-blind symbol: a distinct white shape per block colour, so
  /// colour is never the only cue.
  static void _symbol(
    Canvas canvas,
    Rect rect,
    double side,
    JewelColor jewel,
    double opacity,
  ) {
    final c = rect.center;
    final r = side * 0.2;
    final path = symbolPath(jewel, c, r);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = side * 0.07
        ..strokeJoin = StrokeJoin.round
        ..color = const Color(0xFF1B2A49).withValues(alpha: 0.7 * opacity),
    );
    canvas.drawPath(
      path,
      Paint()..color = Colors.white.withValues(alpha: 0.95 * opacity),
    );
  }

  /// Shape used for each colour in colour-blind mode.
  static Path symbolPath(JewelColor jewel, Offset c, double r) {
    Path poly(List<Offset> pts) => Path()..addPolygon(pts, true);
    switch (jewel) {
      case JewelColor.ruby: // circle
        return Path()..addOval(Rect.fromCircle(center: c, radius: r * 0.85));
      case JewelColor.amber: // triangle
        return poly([
          c + Offset(0, -r),
          c + Offset(r * 0.95, r * 0.75),
          c + Offset(-r * 0.95, r * 0.75),
        ]);
      case JewelColor.topaz: // star
        return poly([
          for (var i = 0; i < 10; i++)
            c +
                Offset.fromDirection(
                  -math.pi / 2 + i * math.pi / 5,
                  i.isEven ? r * 1.05 : r * 0.45,
                ),
        ]);
      case JewelColor.emerald: // diamond
        return poly([
          c + Offset(0, -r),
          c + Offset(r * 0.8, 0),
          c + Offset(0, r),
          c + Offset(-r * 0.8, 0),
        ]);
      case JewelColor.aqua: // square
        return Path()..addRect(
          Rect.fromCenter(center: c, width: r * 1.5, height: r * 1.5),
        );
      case JewelColor.sapphire: // plus
        final t = r * 0.38;
        return Path()
          ..addRect(Rect.fromCenter(center: c, width: r * 2, height: t * 2))
          ..addRect(Rect.fromCenter(center: c, width: t * 2, height: r * 2));
      case JewelColor.amethyst: // heart
        return Path()
          ..moveTo(c.dx, c.dy + r * 0.9)
          ..cubicTo(
            c.dx - r * 1.4,
            c.dy - r * 0.1,
            c.dx - r * 0.7,
            c.dy - r * 1.2,
            c.dx,
            c.dy - r * 0.4,
          )
          ..cubicTo(
            c.dx + r * 0.7,
            c.dy - r * 1.2,
            c.dx + r * 1.4,
            c.dy - r * 0.1,
            c.dx,
            c.dy + r * 0.9,
          )
          ..close();
    }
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
  static void paintEmptySlot(
    Canvas canvas,
    Rect cell, {
    Color color = GameColors.emptySlot,
  }) {
    final side = cell.shortestSide;
    final rect = cell.deflate(side * gapFraction);
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(side * 0.2));
    canvas.drawRRect(rrect, Paint()..color = color);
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
