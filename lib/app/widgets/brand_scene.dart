import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../game/rendering/block_painting.dart';
import '../theme/game_colors.dart';

/// Brand artwork: a golden L-piece dropping into its glowing gap on the
/// board. Drawn on the splash screen and, by tool/brand, for the app icon
/// and store graphics, so they always match.
abstract final class BrandScene {
  /// Sky → lilac → pink. [sky] is also the native launch colour.
  static const sky = Color(0xFF5CC4FF);
  static const gradient = LinearGradient(
    begin: Alignment(-0.5, -1),
    end: Alignment(0.5, 1),
    colors: [sky, Color(0xFFA99BFF), Color(0xFFFF9CC8)],
    stops: [0, 0.55, 1],
  );

  static const _colors = [
    GameColors.ruby,
    GameColors.amber,
    GameColors.topaz,
    GameColors.emerald,
    GameColors.aqua,
    GameColors.sapphire,
    GameColors.amethyst,
  ];

  /// Board with an L-shaped gap ('*'); digits index [_colors].
  static const boardRows = ['.....', '0**4.', '33*46', '55*16'];

  /// The piece that fits the gap, as (column, row).
  static const lPiece = [(0, 0), (1, 0), (1, 1), (1, 2)];

  static Color _light(Color c, double t) => Color.lerp(c, Colors.white, t)!;

  /// Darker but still saturated; yellow turns orange rather than brown.
  static Color _deep(Color c, double t) {
    final h = HSLColor.fromColor(c);
    final warm = h.hue > 25 && h.hue < 60;
    return h
        .withHue(h.hue - (warm ? 22 * t : 0))
        .withLightness(h.lightness * (1 - t * (warm ? 0.55 : 0.8)))
        .toColor();
  }

  static Paint _blurred(Color color, double sigma) => Paint()
    ..color = color
    ..maskFilter = MaskFilter.blur(BlurStyle.normal, sigma);

  /// Gradient with soft light rays and a glow around [focus].
  static void paintSky(Canvas canvas, Size size, Offset focus) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..shader = gradient.createShader(rect));
    final ray = Paint()..color = Colors.white.withValues(alpha: 0.16);
    const count = 16;
    final far = size.longestSide * 1.5;
    for (var i = 0; i < count; i++) {
      final a = i * 2 * math.pi / count + 0.13;
      const half = math.pi / count / 2;
      canvas.drawPath(
        Path()..addPolygon([
          focus,
          focus + Offset.fromDirection(a - half, far),
          focus + Offset.fromDirection(a + half, far),
        ], true),
        ray,
      );
    }
    final r = size.shortestSide * 0.53;
    canvas.drawCircle(
      focus,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: 0.75),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: focus, radius: r)),
    );
  }

  /// One extra-glossy block.
  static void _block(Canvas canvas, Rect cell, Color color) {
    final s = cell.width;
    final r = cell.deflate(s * 0.025);
    final body = RRect.fromRectAndRadius(r, Radius.circular(s * 0.21));
    canvas.drawRRect(
      body,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_light(color, 0.4), _deep(color, 0.16)],
        ).createShader(r),
    );
    final facet = r.deflate(s * 0.14);
    canvas.drawRRect(
      RRect.fromRectAndRadius(facet, Radius.circular(s * 0.13)),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_light(color, 0.42), color],
        ).createShader(facet),
    );
    // Glass reflection over the top half.
    canvas.save();
    canvas.clipRRect(body);
    canvas.drawPath(
      Path()
        ..moveTo(r.left, r.top)
        ..lineTo(r.right, r.top)
        ..lineTo(r.right, r.top + s * 0.26)
        ..quadraticBezierTo(
          r.center.dx,
          r.top + s * 0.54,
          r.left,
          r.top + s * 0.44,
        )
        ..close(),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.center,
          colors: [
            Colors.white.withValues(alpha: 0.55),
            Colors.white.withValues(alpha: 0.06),
          ],
        ).createShader(r),
    );
    canvas.restore();
    final glint = Paint()..color = Colors.white.withValues(alpha: 0.95);
    canvas.drawOval(
      Rect.fromLTWH(r.left + s * 0.13, r.top + s * 0.09, s * 0.32, s * 0.14),
      glint,
    );
    canvas.drawCircle(
      Offset(r.left + s * 0.54, r.top + s * 0.15),
      s * 0.035,
      glint,
    );
    canvas.drawRRect(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.05
        ..color = GameColors.outlineNavy,
    );
  }

  /// The board, with the top-left cell at [origin].
  static void paintBoard(
    Canvas canvas,
    List<String> rows,
    double s,
    Offset origin,
  ) {
    final area = origin & Size(rows.first.length * s, rows.length * s);
    final outer = area.inflate(s * 0.19);
    final panel = RRect.fromRectAndRadius(outer, Radius.circular(s * 0.42));
    canvas.drawRRect(
      panel.shift(Offset(0, s * 0.36)),
      _blurred(const Color(0x77301060), s * 0.19),
    );
    canvas.drawRRect(
      panel.shift(Offset(0, s * 0.22)),
      Paint()..color = const Color(0xFF0D1233),
    );
    LinearGradient down(Color a, Color b) => LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [a, b],
    );
    canvas.drawRRect(
      panel,
      Paint()
        ..shader = down(
          const Color(0xFF34407E),
          GameColors.board,
        ).createShader(outer),
    );
    canvas.drawRRect(
      panel.deflate(s * 0.03),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.06
        ..shader = down(
          const Color(0xFF9FB0FF),
          const Color(0xFF3A4585),
        ).createShader(outer),
    );
    void eachCell(void Function(Rect cell, String ch) draw) {
      for (var y = 0; y < rows.length; y++) {
        for (var x = 0; x < rows[y].length; x++) {
          draw(origin + Offset(x * s, y * s) & Size.square(s), rows[y][x]);
        }
      }
    }

    eachCell((cell, ch) {
      final slot = RRect.fromRectAndRadius(
        cell.deflate(s * 0.05),
        Radius.circular(s * 0.2),
      );
      canvas.drawRRect(slot, Paint()..color = const Color(0xFF141A3C));
      canvas.drawRRect(
        slot.shift(Offset(0, s * 0.03)).deflate(s * 0.025),
        Paint()..color = const Color(0xFF2E3A74),
      );
      if (ch != '*') return;
      canvas.drawRRect(
        slot,
        _blurred(const Color(0xCCFFE27A), s * 0.12)..blendMode = BlendMode.plus,
      );
      canvas.drawRRect(
        slot.deflate(s * 0.03),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.07
          ..color = GameColors.lineGlow,
      );
    });
    eachCell((cell, ch) {
      final i = int.tryParse(ch);
      if (i != null) _block(canvas, cell, _colors[i]);
    });
  }

  /// A solid piece centred on [center]; [lift] is the height of its sides.
  static void paintPiece(
    Canvas canvas,
    List<(int, int)> cells,
    Color color,
    double s,
    Offset center, {
    double angle = 0,
    double lift = 18,
  }) {
    final columns = cells.map((e) => e.$1).reduce(math.max) + 1;
    final height = cells.map((e) => e.$2).reduce(math.max) + 1;
    void placed(double dy, void Function() draw) {
      canvas.save();
      canvas.translate(center.dx, center.dy + dy);
      canvas.rotate(angle);
      canvas.translate(-columns * s / 2, -height * s / 2);
      draw();
      canvas.restore();
    }

    Rect cell((int, int) p) => Rect.fromLTWH(p.$1 * s, p.$2 * s, s, s);
    void layer(double dy, double grow, Paint paint) => placed(dy, () {
      for (final p in cells) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            cell(p).inflate(s * grow),
            Radius.circular(s * 0.21),
          ),
          paint,
        );
      }
    });

    layer(lift, 0.075, _blurred(const Color(0xCCFFF6D0), s * 0.16));
    final steps = lift.ceil();
    if (steps > 0) {
      final navy = Paint()..color = GameColors.outlineNavy;
      final side = Paint()..color = _deep(color, 0.5);
      for (var i = steps; i >= 0; i--) {
        layer(lift * i / steps, 0.01, navy);
      }
      for (var i = steps; i >= 0; i--) {
        layer(lift * i / steps, -0.045, side);
      }
    }
    placed(0, () {
      for (final p in cells) {
        _block(canvas, cell(p), color);
      }
    });
  }

  /// Golden speed streak ending at [to].
  static void paintTrail(Canvas canvas, Offset from, Offset to, double width) {
    final d = to - from;
    final n = Offset(-d.dy, d.dx) / d.distance;
    final box = Rect.fromPoints(from, to);
    for (final (part, color, blur) in const [
      (1.0, Color(0xFFFFC94A), 12.0),
      (0.6, Color(0xFFFFF0A8), 6.0),
      (0.28, Colors.white, 3.0),
    ]) {
      canvas.drawPath(
        Path()..addPolygon([
          from,
          to + n * (width * part / 2),
          to - n * (width * part / 2),
        ], true),
        Paint()
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur)
          ..shader = LinearGradient(
            begin: Alignment(d.dx > 0 ? -1 : 1, d.dy > 0 ? -1 : 1),
            end: Alignment(d.dx > 0 ? 1 : -1, d.dy > 0 ? 1 : -1),
            colors: [color.withValues(alpha: 0), color],
          ).createShader(box),
      );
    }
  }

  /// White sparkles at (x, y, radius).
  static void paintSparkles(
    Canvas canvas,
    List<(double, double, double)> points, {
    double opacity = 1,
  }) {
    for (final (x, y, r) in points) {
      if (r <= 0) continue;
      canvas.drawPath(
        BlockPainting.sparklePath(Offset(x, y), r * 1.25),
        _blurred(Colors.white.withValues(alpha: 0.6 * opacity), r * 0.2),
      );
      canvas.drawPath(
        BlockPainting.sparklePath(Offset(x, y), r),
        Paint()..color = Colors.white.withValues(alpha: opacity),
      );
    }
  }
}

/// The board with the golden piece falling into its gap. [drop] runs from 0
/// (above the board) to 1 (in place, with sparkles).
class BrandDropScene extends StatelessWidget {
  const BrandDropScene({super.key, required this.drop});

  final Animation<double> drop;

  /// Width ÷ height of the scene.
  static const aspectRatio = 5.5 / 4.7;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: AspectRatio(
      aspectRatio: aspectRatio,
      child: RepaintBoundary(child: CustomPaint(painter: _DropPainter(drop))),
    ),
  );
}

class _DropPainter extends CustomPainter {
  _DropPainter(this.drop) : super(repaint: drop);

  final Animation<double> drop;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 5.5;
    final origin = Offset(s * 0.25, s * 0.25);
    BrandScene.paintBoard(canvas, BrandScene.boardRows, s, origin);
    final fall = Curves.easeInCubic.transform(math.min(1, drop.value / 0.75));
    // The L covers columns 1–2 and rows 1–3 of the board.
    final home = origin + Offset(2 * s, 2.5 * s);
    BrandScene.paintPiece(
      canvas,
      BrandScene.lPiece,
      GameColors.topaz,
      s,
      home - Offset(0, 5.2 * s * (1 - fall)),
      angle: 0.35 * (1 - fall),
      lift: s * 0.2 * (1 - fall),
    );
    final pop = ((drop.value - 0.75) / 0.25).clamp(0.0, 1.0);
    BrandScene.paintSparkles(canvas, [
      (origin.dx + s * 0.9, origin.dy + s * 0.9, s * 0.42 * pop),
      (origin.dx + s * 3.2, origin.dy + s * 1.1, s * 0.34 * pop),
      (origin.dx + s * 3.05, origin.dy + s * 3.8, s * 0.28 * pop),
    ]);
  }

  @override
  bool shouldRepaint(_DropPainter old) => old.drop != drop;
}
