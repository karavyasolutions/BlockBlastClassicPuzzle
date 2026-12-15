import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../game/models/jewel_color.dart';
import '../../game/rendering/block_painting.dart';
import '../../game/rendering/block_theme.dart';

/// Decorative jewel blocks drifting slowly behind menu screens. Subtle by
/// design; static when [animate] is false (reduced effects / animations off).
class FloatingBlocks extends StatefulWidget {
  const FloatingBlocks({super.key, this.animate = true, this.opacity = 0.35});

  final bool animate;
  final double opacity;

  @override
  State<FloatingBlocks> createState() => _FloatingBlocksState();
}

class _FloatingBlocksState extends State<FloatingBlocks>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 24),
  );

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(FloatingBlocks oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    if (widget.animate && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.animate) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: _FloatingBlocksPainter(
            _controller,
            widget.opacity,
            BlockThemeScope.of(context),
          ),
        ),
      ),
    );
  }
}

class _FloatingBlocksPainter extends CustomPainter {
  _FloatingBlocksPainter(this.progress, this.opacity, this.theme)
    : super(repaint: progress);

  final Animation<double> progress;
  final double opacity;
  final BlockTheme theme;

  // Fixed layout (fractions of the screen) so it looks hand-placed.
  static const _blocks = [
    (0.08, 0.10, 0.11, JewelColor.ruby, 0.0),
    (0.82, 0.07, 0.09, JewelColor.topaz, 0.3),
    (0.90, 0.32, 0.07, JewelColor.aqua, 0.6),
    (0.05, 0.42, 0.08, JewelColor.amethyst, 0.15),
    (0.78, 0.58, 0.10, JewelColor.emerald, 0.45),
    (0.12, 0.74, 0.09, JewelColor.sapphire, 0.75),
    (0.86, 0.86, 0.08, JewelColor.amber, 0.9),
    (0.40, 0.93, 0.06, JewelColor.ruby, 0.5),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value * 2 * math.pi;
    final unit = size.shortestSide;
    for (final (fx, fy, fs, color, phase) in _blocks) {
      final side = unit * fs;
      final dy = math.sin(t + phase * 2 * math.pi) * unit * 0.02;
      final angle = math.sin(t + phase * 4) * 0.12;
      final center = Offset(size.width * fx, size.height * fy + dy);
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(angle);
      BlockPainting.paintThemedBlock(
        canvas,
        Rect.fromCenter(center: Offset.zero, width: side, height: side),
        theme.withSymbols(false), // decoration: no accessibility symbols
        color,
        opacity: opacity,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_FloatingBlocksPainter oldDelegate) =>
      oldDelegate.opacity != opacity || oldDelegate.theme != theme;
}
