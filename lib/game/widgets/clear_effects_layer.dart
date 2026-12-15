import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/theme/game_colors.dart';
import '../logic/feedback_text.dart';
import '../logic/turn_resolver.dart';
import '../rendering/board_painter.dart';
import '../rendering/effects_painter.dart';
import 'outlined_text.dart';
import '../rendering/block_theme.dart';
import '../../app/theme/typography.dart';

/// Overlay (same size as the board) that plays line-clear feedback for
/// every placement that clears lines: block wave, sparkles, floating score
/// and combo text. Purely cosmetic: game state is already final, so play
/// continues immediately and several effects may overlap.
class ClearEffectsLayer extends StatefulWidget {
  const ClearEffectsLayer({
    super.key,
    required this.placements,
    required this.boardWidth,
    required this.boardHeight,
    this.palette,
    this.reduceEffects = false,
    this.duration = const Duration(milliseconds: 900),
  });

  final Stream<PlacementOutcome> placements;
  final int boardWidth;
  final int boardHeight;

  /// Block theme; defaults to the app's active theme ([BlockThemeScope]).
  final BlockTheme? palette;
  final bool reduceEffects;
  final Duration duration;

  @override
  State<ClearEffectsLayer> createState() => _ClearEffectsLayerState();
}

class _ActiveEffect {
  _ActiveEffect(this.outcome, this.controller);
  final PlacementOutcome outcome;
  final AnimationController controller;
}

class _ClearEffectsLayerState extends State<ClearEffectsLayer>
    with TickerProviderStateMixin {
  final List<_ActiveEffect> _effects = [];
  StreamSubscription<PlacementOutcome>? _sub;

  @override
  void initState() {
    super.initState();
    _sub = widget.placements.listen(_onPlacement);
  }

  @override
  void didUpdateWidget(ClearEffectsLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.placements != widget.placements) {
      _sub?.cancel();
      _sub = widget.placements.listen(_onPlacement);
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    for (final e in _effects) {
      e.controller.dispose();
    }
    super.dispose();
  }

  void _onPlacement(PlacementOutcome outcome) {
    if (!outcome.clearedAny || !mounted) return;
    final controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );
    final effect = _ActiveEffect(outcome, controller);
    controller.forward().whenComplete(() {
      if (!mounted) return;
      setState(() => _effects.remove(effect));
      controller.dispose();
    });
    setState(() => _effects.add(effect));
  }

  @override
  Widget build(BuildContext context) {
    if (_effects.isEmpty) return const SizedBox.expand();
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            for (final e in _effects) ...[
              Positioned.fill(
                child: CustomPaint(
                  painter: ClearEffectPainter(
                    outcome: e.outcome,
                    progress: e.controller,
                    boardWidth: widget.boardWidth,
                    boardHeight: widget.boardHeight,
                    palette: widget.palette ?? BlockThemeScope.of(context),
                    reduceEffects: widget.reduceEffects,
                    bigClear: FeedbackText.isBigClear(e.outcome),
                  ),
                ),
              ),
              _floatingText(e, size),
            ],
          ],
        );
      },
    );
  }

  /// Headline, points and combo, centred on the cleared area.
  Widget _floatingText(_ActiveEffect e, Size size) {
    final outcome = e.outcome;
    final grid = BoardPainter.gridRect(size);
    final cellW = grid.width / widget.boardWidth;
    final cellH = grid.height / widget.boardHeight;
    final cells = outcome.clearedCells.keys;
    final cx = cells.map((p) => p.x).reduce((a, b) => a + b) / cells.length;
    final cy = cells.map((p) => p.y).reduce((a, b) => a + b) / cells.length;
    final anchor = Offset(
      grid.left + (cx + 0.5) * cellW,
      grid.top + (cy + 0.5) * cellH,
    );

    final big = FeedbackText.isBigClear(outcome);
    final unit = size.shortestSide;
    final score = outcome.score;
    final combo = score.multiplier;

    final column = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        OutlinedText(
          FeedbackText.headline(outcome)!,
          fontSize: unit * (big ? 0.11 : 0.085),
          color: outcome.isPerfectClear ? GameColors.topaz : Colors.white,
        ),
        OutlinedText(
          '+${score.linePoints + score.perfectClearBonus}',
          fontSize: unit * 0.065,
          color: GameColors.topaz,
        ),
        if (combo > 1)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: _ComboChip(multiplier: combo, fontSize: unit * 0.045),
          ),
      ],
    );

    return Positioned(
      left: 0,
      right: 0,
      top: 0,
      bottom: 0,
      child: AnimatedBuilder(
        animation: e.controller,
        builder: (context, child) {
          final t = e.controller.value;
          final opacity = t < 0.75 ? 1.0 : 1 - (t - 0.75) / 0.25;
          final rise = widget.reduceEffects
              ? 0.0
              : -cellH * 1.2 * Curves.easeOut.transform(t);
          final scale = widget.reduceEffects
              ? 1.0
              : 0.6 + 0.4 * Curves.elasticOut.transform(math.min(1, t / 0.35));
          // Keep the text inside the board horizontally and vertically.
          final align = Alignment(
            (anchor.dx / size.width * 2 - 1).clamp(-0.6, 0.6),
            ((anchor.dy + rise) / size.height * 2 - 1).clamp(-0.7, 0.7),
          );
          return Align(
            alignment: align,
            child: Opacity(
              opacity: opacity.clamp(0.0, 1.0),
              child: Transform.scale(scale: scale, child: child),
            ),
          );
        },
        child: column,
      ),
    );
  }
}

class _ComboChip extends StatelessWidget {
  const _ComboChip({required this.multiplier, required this.fontSize});

  final int multiplier;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [GameColors.amethyst, GameColors.sapphire],
        ),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: GameColors.outlineNavy, width: 2),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: fontSize * 0.7,
          vertical: fontSize * 0.2,
        ),
        child: Text(
          'Combo ×$multiplier',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w900,
            fontFamily: AppFonts.display,
            fontSize: fontSize,
          ),
        ),
      ),
    );
  }
}
