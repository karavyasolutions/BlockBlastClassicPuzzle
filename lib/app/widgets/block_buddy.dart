import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../game/models/jewel_color.dart';
import '../../game/rendering/block_painting.dart';
import '../../game/rendering/block_theme.dart';
import '../theme/game_colors.dart';
import '../theme/typography.dart';

/// Expressions for [BlockBuddy].
enum BuddyMood {
  /// Default friendly smile.
  happy,

  /// Big open smile and raised eyebrows (celebrations).
  excited,

  /// Closed eyes and a "z" (pause screen).
  sleepy,

  /// Gentle, reassuring smile (game over).
  proud,
}

/// The game's original mascot: a smiling jewel block with eyes and rosy
/// cheeks. Blinks and bounces gently; static with [animate] false.
class BlockBuddy extends StatefulWidget {
  const BlockBuddy({
    super.key,
    this.size = 72,
    this.mood = BuddyMood.happy,
    this.color = JewelColor.topaz,
    this.animate = true,
  });

  final double size;
  final BuddyMood mood;
  final JewelColor color;
  final bool animate;

  @override
  State<BlockBuddy> createState() => _BlockBuddyState();
}

class _BlockBuddyState extends State<BlockBuddy>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  );

  /// Also honours the system-wide "remove animations" setting.
  bool get _animate =>
      widget.animate && !MediaQuery.disableAnimationsOf(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(BlockBuddy oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    if (_animate && !_c.isAnimating) _c.repeat();
    if (!_animate && _c.isAnimating) {
      _c
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = BlockThemeScope.of(context).withSymbols(false);
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = _c.value;
          final excited = widget.mood == BuddyMood.excited;
          final bounce =
              math.sin(t * 2 * math.pi * (excited ? 2 : 1)).abs() *
              widget.size *
              (excited ? 0.1 : 0.04);
          // Blink briefly near the end of each cycle.
          final blink = _animate && t > 0.92 && t < 0.97;
          return Transform.translate(
            offset: Offset(0, -bounce),
            child: CustomPaint(
              size: Size.square(widget.size),
              painter: _BuddyPainter(
                theme: theme,
                color: widget.color,
                mood: widget.mood,
                blink: blink,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _BuddyPainter extends CustomPainter {
  _BuddyPainter({
    required this.theme,
    required this.color,
    required this.mood,
    required this.blink,
  });

  final BlockTheme theme;
  final JewelColor color;
  final BuddyMood mood;
  final bool blink;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final body = Offset.zero & size;
    BlockPainting.paintThemedBlock(canvas, body, theme, color);

    final ink = Paint()..color = GameColors.outlineNavy;
    final eyeY = s * 0.44;
    final eyeDx = s * 0.17;
    final center = s / 2;

    // Rosy cheeks.
    final cheek = Paint()..color = const Color(0x55FF6B8B);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center - s * 0.26, s * 0.6),
        width: s * 0.14,
        height: s * 0.08,
      ),
      cheek,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center + s * 0.26, s * 0.6),
        width: s * 0.14,
        height: s * 0.08,
      ),
      cheek,
    );

    // Eyes.
    final closed = blink || mood == BuddyMood.sleepy;
    for (final dx in [-eyeDx, eyeDx]) {
      final c = Offset(center + dx, eyeY);
      if (closed) {
        canvas.drawArc(
          Rect.fromCenter(center: c, width: s * 0.13, height: s * 0.08),
          0,
          math.pi,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = s * 0.035
            ..strokeCap = StrokeCap.round
            ..color = GameColors.outlineNavy,
        );
      } else {
        canvas.drawOval(
          Rect.fromCenter(center: c, width: s * 0.13, height: s * 0.16),
          ink,
        );
        canvas.drawCircle(
          c + Offset(-s * 0.02, -s * 0.03),
          s * 0.025,
          Paint()..color = Colors.white,
        );
      }
    }

    // Mouth.
    final mouthC = Offset(center, s * 0.63);
    switch (mood) {
      case BuddyMood.excited:
        final mouth = Path()
          ..moveTo(mouthC.dx - s * 0.13, mouthC.dy - s * 0.02)
          ..quadraticBezierTo(
            mouthC.dx,
            mouthC.dy + s * 0.2,
            mouthC.dx + s * 0.13,
            mouthC.dy - s * 0.02,
          )
          ..close();
        canvas.drawPath(mouth, ink);
        canvas.drawCircle(
          mouthC + Offset(0, s * 0.07),
          s * 0.04,
          Paint()..color = const Color(0xFFFF7A8A),
        );
      case BuddyMood.sleepy:
        canvas.drawOval(
          Rect.fromCenter(center: mouthC, width: s * 0.08, height: s * 0.06),
          ink,
        );
        final z = TextPainter(
          text: TextSpan(
            text: 'z',
            style: TextStyle(
              fontSize: s * 0.26,
              fontFamily: AppFonts.display,
              fontWeight: FontWeight.w700,
              color: GameColors.outlineNavy,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        z.paint(canvas, Offset(s * 0.8, -s * 0.08));
      case BuddyMood.happy:
      case BuddyMood.proud:
        final w = mood == BuddyMood.proud ? 0.1 : 0.13;
        canvas.drawArc(
          Rect.fromCenter(
            center: mouthC - Offset(0, s * 0.04),
            width: s * w * 2,
            height: s * 0.14,
          ),
          0.15,
          math.pi - 0.3,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = s * 0.04
            ..strokeCap = StrokeCap.round
            ..color = GameColors.outlineNavy,
        );
    }
  }

  @override
  bool shouldRepaint(_BuddyPainter old) =>
      old.theme != theme ||
      old.color != color ||
      old.mood != mood ||
      old.blink != blink;
}
