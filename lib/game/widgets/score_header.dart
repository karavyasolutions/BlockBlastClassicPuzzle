import 'package:material_ui/material_ui.dart';

import '../../app/theme/game_colors.dart';
import '../../app/theme/typography.dart';

/// Top bar: best score (crown) on the left, current score in the centre and
/// the active combo on the right. [leading] hosts the pause button;
/// [trailing] hosts the debug menu in debug builds.
class ScoreHeader extends StatelessWidget {
  const ScoreHeader({
    super.key,
    required this.score,
    required this.bestScore,
    required this.comboMultiplier,
    this.leading,
    this.trailing,
    this.animate = true,
  });

  final int score;
  final int bestScore;

  /// Multiplier of the active combo; hidden when below 2.
  final int comboMultiplier;
  final Widget? leading;
  final Widget? trailing;

  /// Count the score up smoothly (off with reduced effects).
  final bool animate;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                if (leading != null) ...[leading!, const SizedBox(width: 8)],
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: _Pill(
                      key: const ValueKey('best-score'),
                      icon: Icons.emoji_events_rounded,
                      iconColor: GameColors.amber,
                      label: '$bestScore',
                      semantics: 'Best score $bestScore',
                    ),
                  ),
                ),
              ],
            ),
          ),
          Semantics(
            label: 'Score $score',
            excludeSemantics: true,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'SCORE',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.5,
                    color: GameColors.outlineNavy,
                  ),
                ),
                TweenAnimationBuilder<int>(
                  tween: IntTween(end: score),
                  duration: animate
                      ? const Duration(milliseconds: 350)
                      : Duration.zero,
                  builder: (context, value, _) => Text(
                    '$value',
                    key: const ValueKey('score-value'),
                    style: const TextStyle(
                      fontSize: 32,
                      height: 1.1,
                      fontWeight: FontWeight.w900,
                      fontFamily: AppFonts.display,
                      color: GameColors.outlineNavy,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: comboMultiplier >= 2
                      ? _Pill(
                          key: ValueKey('combo-$comboMultiplier'),
                          icon: Icons.local_fire_department_rounded,
                          iconColor: GameColors.ruby,
                          label: '×$comboMultiplier',
                          semantics: 'Combo times $comboMultiplier',
                        )
                      : const SizedBox.shrink(),
                ),
                ?trailing,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.semantics,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String semantics;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semantics,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: GameColors.trayCard,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 12, 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: iconColor, size: 20),
              const SizedBox(width: 4),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  fontFamily: AppFonts.display,
                  color: GameColors.outlineNavy,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
