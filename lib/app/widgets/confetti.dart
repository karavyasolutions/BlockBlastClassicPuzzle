import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/game_colors.dart';

/// One-shot confetti burst (e.g. a new best score). Lightweight: a fixed set
/// of pieces drawn by one painter. Callers skip it with reduced effects.
class ConfettiBurst extends StatefulWidget {
  const ConfettiBurst({
    super.key,
    this.pieces = 70,
    this.duration = const Duration(milliseconds: 2200),
    this.delay = Duration.zero,
  });

  final int pieces;
  final Duration duration;
  final Duration delay;

  @override
  State<ConfettiBurst> createState() => _ConfettiBurstState();
}

class _ConfettiBurstState extends State<ConfettiBurst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: widget.delay + widget.duration,
  )..forward();

  late final List<_Piece> _pieces = () {
    final r = math.Random(7);
    const colors = [
      GameColors.ruby,
      GameColors.amber,
      GameColors.topaz,
      GameColors.emerald,
      GameColors.aqua,
      GameColors.sapphire,
      GameColors.amethyst,
    ];
    return List.generate(
      widget.pieces,
      (i) => _Piece(
        x: r.nextDouble(),
        speed: 0.6 + r.nextDouble() * 0.6,
        drift: (r.nextDouble() - 0.5) * 0.3,
        spin: (r.nextDouble() - 0.5) * 12,
        size: 6 + r.nextDouble() * 6,
        color: colors[i % colors.length],
        round: r.nextBool(),
      ),
    );
  }();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.delay + widget.duration;
    final start = widget.delay.inMicroseconds / total.inMicroseconds;
    return IgnorePointer(
      child: CustomPaint(
        size: Size.infinite,
        painter: _ConfettiPainter(
          CurvedAnimation(parent: _c, curve: Interval(start, 1)),
          _pieces,
        ),
      ),
    );
  }
}

class _Piece {
  const _Piece({
    required this.x,
    required this.speed,
    required this.drift,
    required this.spin,
    required this.size,
    required this.color,
    required this.round,
  });

  final double x;
  final double speed;
  final double drift;
  final double spin;
  final double size;
  final Color color;
  final bool round;
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.progress, this.pieces) : super(repaint: progress);

  final Animation<double> progress;
  final List<_Piece> pieces;

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    if (t <= 0 || t >= 1) return;
    final fade = t > 0.8 ? (1 - t) / 0.2 : 1.0;
    for (final p in pieces) {
      final y = -20 + (size.height + 40) * t * p.speed;
      final x =
          size.width * (p.x + p.drift * t) + math.sin(t * 10 + p.x * 20) * 12;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(p.spin * t);
      final paint = Paint()..color = p.color.withValues(alpha: fade);
      if (p.round) {
        canvas.drawCircle(Offset.zero, p.size / 2, paint);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: p.size,
              height: p.size * 0.55,
            ),
            const Radius.circular(2),
          ),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => false;
}
