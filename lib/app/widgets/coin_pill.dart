import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/game_colors.dart';
import '../theme/typography.dart';

/// The game coin used everywhere coins appear: a shiny gold coin with a
/// raised rim and an embossed star (no currency symbol).
class CoinIcon extends StatelessWidget {
  const CoinIcon({super.key, this.size = 24});

  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(size: Size.square(size), painter: const CoinPainter()),
  );
}

/// Paints [CoinIcon]; also usable directly on a canvas.
class CoinPainter extends CustomPainter {
  const CoinPainter();

  static const _light = Color(0xFFFFF2A8);
  static const _gold = Color(0xFFFFC93C);
  static const _deep = Color(0xFFE8961E);
  static const _rim = Color(0xFFB8690F);

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.shortestSide / 2;
    final c = size.center(Offset.zero);
    final outer = Rect.fromCircle(center: c, radius: r);

    // Navy outline, matching the rest of the UI.
    canvas.drawCircle(c, r, Paint()..color = GameColors.outlineNavy);
    // Rim: darker gold ring.
    final rimR = r * 0.9;
    canvas.drawCircle(
      c,
      rimR,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_gold, _rim],
        ).createShader(outer),
    );
    // Face: bright gold, lit from the top left.
    final faceR = r * 0.7;
    canvas.drawCircle(
      c,
      faceR,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.35, -0.4),
          radius: 0.9,
          colors: [_light, _gold, _deep],
          stops: [0, 0.55, 1],
        ).createShader(Rect.fromCircle(center: c, radius: faceR)),
    );
    // Thin groove between rim and face.
    canvas.drawCircle(
      c,
      faceR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.06
        ..color = _rim.withValues(alpha: 0.75),
    );
    // Embossed star: dark shadow offset, then the star.
    final star = _star(c, faceR * 0.62);
    canvas.drawPath(
      star.shift(Offset(r * 0.04, r * 0.05)),
      Paint()..color = _rim.withValues(alpha: 0.6),
    );
    canvas.drawPath(
      star,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFFBE0), _gold],
        ).createShader(Rect.fromCircle(center: c, radius: faceR * 0.62)),
    );
    // Shine.
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: rimR * 0.82),
      math.pi * 1.1,
      math.pi * 0.35,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = r * 0.09
        ..color = Colors.white.withValues(alpha: 0.7),
    );
  }

  static Path _star(Offset c, double radius) => Path()
    ..addPolygon([
      for (var i = 0; i < 10; i++)
        c +
            Offset.fromDirection(
              -math.pi / 2 + i * math.pi / 5,
              i.isEven ? radius : radius * 0.45,
            ),
    ], true);

  @override
  bool shouldRepaint(CoinPainter oldDelegate) => false;
}

/// Rounded white pill showing the coin balance.
class CoinPill extends StatelessWidget {
  const CoinPill({super.key, required this.coins, this.onTap});

  final int coins;

  /// Optional action, e.g. open the Shop.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final pill = DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: GameColors.outlineNavy, width: 2.5),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 6, 16, 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CoinIcon(size: 26),
            const SizedBox(width: 6),
            Text(
              '$coins',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                fontFamily: AppFonts.display,
                color: GameColors.outlineNavy,
              ),
            ),
          ],
        ),
      ),
    );
    return Semantics(
      label: '$coins coins',
      button: onTap != null,
      excludeSemantics: true,
      child: onTap == null ? pill : GestureDetector(onTap: onTap, child: pill),
    );
  }
}
