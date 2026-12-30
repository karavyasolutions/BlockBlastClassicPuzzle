// App icon and Play Store feature graphic, composed from [BrandScene].
// Rendered to PNG by generate_brand_assets_test.dart.
import 'package:jewel_lines/app/theme/game_colors.dart';
import 'package:jewel_lines/app/theme/typography.dart';
import 'package:jewel_lines/app/widgets/brand_scene.dart';
import 'package:jewel_lines/app/widgets/game_logo.dart';
import 'package:material_ui/material_ui.dart';

class _Art extends CustomPainter {
  const _Art(this.draw);

  final void Function(Canvas canvas, Size size) draw;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    draw(canvas, size);
  }

  @override
  bool shouldRepaint(_Art old) => true;
}

/// Rows below the visible ones let the board run off the bottom edge.
const _rows = [...BrandScene.boardRows, '41.02', '63355'];

// The icon is composed on a 512×512 grid.
void _board(Canvas canvas) =>
    BrandScene.paintBoard(canvas, _rows, 84, const Offset(46, 176));

void _piece(Canvas canvas) {
  BrandScene.paintTrail(
    canvas,
    const Offset(420, -40),
    const Offset(276, 170),
    190,
  );
  BrandScene.paintPiece(
    canvas,
    BrandScene.lPiece,
    GameColors.topaz,
    86,
    const Offset(262, 168),
    angle: 0.2,
  );
  BrandScene.paintSparkles(canvas, const [
    (110, 120, 34),
    (430, 190, 28),
    (70, 210, 16),
  ]);
}

void _frame(Canvas canvas) {
  const full = Rect.fromLTWH(0, 0, 512, 512);
  final edge = RRect.fromRectAndRadius(
    full.deflate(9),
    const Radius.circular(104),
  );
  canvas.drawPath(
    Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(full)
      ..addRRect(edge),
    Paint()..color = Colors.white,
  );
  canvas.drawRRect(
    edge,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Colors.white, Color(0xFFD9CCFF)],
      ).createShader(full),
  );
}

/// The full square icon with its glossy white frame.
class IconArt extends StatelessWidget {
  const IconArt({super.key});

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.infinite,
    painter: _Art((canvas, size) {
      canvas.scale(size.width / 512);
      BrandScene.paintSky(
        canvas,
        const Size.square(512),
        const Offset(270, 190),
      );
      _board(canvas);
      _piece(canvas);
      _frame(canvas);
    }),
  );
}

/// One 108 dp layer of the Android adaptive icon. Phones crop it to the
/// middle 72 dp in their own shape, so the artwork is scaled to fit there.
class IconLayer extends StatelessWidget {
  const IconLayer.background({super.key}) : _front = false;
  const IconLayer.foreground({super.key}) : _front = true;

  final bool _front;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.infinite,
    painter: _Art((canvas, size) {
      if (!_front) BrandScene.paintSky(canvas, size, size.center(Offset.zero));
      canvas.translate(size.width / 2, size.height / 2);
      canvas.scale(size.width * 0.63 / 512);
      canvas.translate(-256, -256);
      _front ? _piece(canvas) : _board(canvas);
    }),
  );
}

/// Sky backdrop on its own.
class BrandBackground extends StatelessWidget {
  const BrandBackground({super.key});

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.infinite,
    painter: _Art((c, s) => BrandScene.paintSky(c, s, s.center(Offset.zero))),
  );
}

/// Play Store feature graphic (1024×500).
class FeatureGraphic extends StatelessWidget {
  const FeatureGraphic({super.key});

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      CustomPaint(
        painter: _Art((canvas, size) {
          BrandScene.paintSky(canvas, size, const Offset(770, 190));
          canvas.save();
          canvas.translate(512, 6);
          _board(canvas);
          _piece(canvas);
          canvas.restore();
          void small(
            List<(int, int)> cells,
            Color color,
            double s,
            Offset at,
            double angle,
          ) => BrandScene.paintPiece(
            canvas,
            cells,
            color,
            s,
            at,
            angle: angle,
            lift: s * 0.2,
          );
          small(
            const [(0, 0), (1, 0), (2, 0), (1, 1)],
            GameColors.amethyst,
            34,
            const Offset(94, 432),
            -0.22,
          );
          small(
            const [(0, 0), (1, 0), (0, 1), (1, 1)],
            GameColors.ruby,
            34,
            const Offset(462, 432),
            0.25,
          );
          small(
            const [(0, 0), (1, 0), (2, 0)],
            GameColors.emerald,
            32,
            const Offset(276, 452),
            0.06,
          );
          BrandScene.paintSparkles(canvas, const [
            (26, 178, 18),
            (548, 44, 20),
            (178, 436, 14),
            (380, 440, 12),
          ]);
        }),
      ),
      const Positioned(
        left: 40,
        top: 40,
        width: 470,
        child: Column(
          children: [
            GameLogo(size: 104),
            SizedBox(height: 16),
            Text(
              'Drag, drop & fill the lines!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: AppFonts.display,
                fontWeight: FontWeight.w700,
                fontSize: 31,
                color: GameColors.outlineNavy,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}
