import 'package:material_ui/material_ui.dart';

import '../../app/theme/game_colors.dart';
import '../../app/widgets/block_buddy.dart';
import '../../app/widgets/confetti.dart';
import '../../app/widgets/joy_button.dart';
import '../../game/models/jewel_color.dart';
import '../../game/widgets/outlined_text.dart';
import '../../app/theme/typography.dart';

/// Friendly game-over card shown over the final board.
///
/// Actions: Play Again and Home. Revive (rewarded ad) is added with ads in
/// Phase 8.
class GameOverOverlay extends StatefulWidget {
  const GameOverOverlay({
    super.key,
    required this.score,
    required this.bestScore,
    required this.isNewBest,
    required this.linesCleared,
    required this.onPlayAgain,
    this.onHome,
    this.reduceEffects = false,
  });

  final int score;
  final int bestScore;
  final bool isNewBest;
  final int linesCleared;
  final VoidCallback onPlayAgain;

  /// `null` hides Home (e.g. when there is no screen to return to).
  final VoidCallback? onHome;
  final bool reduceEffects;

  @override
  State<GameOverOverlay> createState() => _GameOverOverlayState();
}

class _GameOverOverlayState extends State<GameOverOverlay>
    with SingleTickerProviderStateMixin {
  // Waits briefly so the last line-clear effect and final board are seen.
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..forward();

  late final Animation<double> _fade = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.55, 0.85, curve: Curves.easeOut),
  );
  late final Animation<double> _pop = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.55, 1, curve: Curves.easeOutBack),
  );

  bool _pressed = false;

  @override
  void dispose() {
    _intro.dispose();
    super.dispose();
  }

  /// Runs [action] once; later taps on either button are ignored.
  void _once(VoidCallback action) {
    if (_pressed) return;
    _pressed = true;
    action();
  }

  @override
  Widget build(BuildContext context) {
    final card = FadeTransition(
      opacity: _fade,
      child: ColoredBox(
        color: GameColors.outlineNavy.withValues(alpha: 0.45),
        child: Center(
          child: ScaleTransition(
            scale: widget.reduceEffects
                ? const AlwaysStoppedAnimation(1)
                : Tween(begin: 0.85, end: 1.0).animate(_pop),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: GameColors.outlineNavy, width: 3),
                    boxShadow: [
                      BoxShadow(
                        color: GameColors.outlineNavy.withValues(alpha: 0.25),
                        blurRadius: 24,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        BlockBuddy(
                          key: const ValueKey('game-over-buddy'),
                          size: 68,
                          mood: widget.isNewBest
                              ? BuddyMood.excited
                              : BuddyMood.proud,
                          color: JewelColor.emerald,
                          animate: !widget.reduceEffects,
                        ),
                        const SizedBox(height: 8),
                        const OutlinedText(
                          'NO MORE SPACE!',
                          fontSize: 30,
                          color: GameColors.topaz,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          widget.isNewBest
                              ? 'Wow, a new best score!'
                              : encouragement(widget.score),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: GameColors.outlineNavy,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _StatRow(
                          label: 'Score',
                          value: '${widget.score}',
                          highlight: true,
                        ),
                        _StatRow(
                          label: widget.isNewBest ? 'New best!' : 'Best',
                          value: '${widget.bestScore}',
                          icon: Icons.emoji_events_rounded,
                        ),
                        _StatRow(
                          label: 'Lines cleared',
                          value: '${widget.linesCleared}',
                        ),
                        const SizedBox(height: 20),
                        JoyButton(
                          key: const ValueKey('play-again'),
                          label: 'PLAY AGAIN',
                          icon: Icons.replay_rounded,
                          onPressed: () => _once(widget.onPlayAgain),
                        ),
                        if (widget.onHome != null) ...[
                          const SizedBox(height: 12),
                          JoyButton(
                            key: const ValueKey('game-over-home'),
                            label: 'HOME',
                            icon: Icons.home_rounded,
                            color: GameColors.sapphire,
                            height: 56,
                            fontSize: 18,
                            onPressed: () => _once(widget.onHome!),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        card,
        if (widget.isNewBest && !widget.reduceEffects)
          const ConfettiBurst(delay: Duration(milliseconds: 650)),
      ],
    );
  }

  /// Friendly, never-shaming messages; picked by score so it varies.
  static String encouragement(int score) {
    const messages = [
      'Great game! Ready for another?',
      'Nice moves! One more round?',
      'So much fun! Play again?',
      'You’re getting better every game!',
    ];
    return messages[score % messages.length];
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow({
    required this.label,
    required this.value,
    this.icon,
    this.highlight = false,
  });

  final String label;
  final String value;
  final IconData? icon;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, color: GameColors.amber, size: 20),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: GameColors.outlineNavy,
            ),
          ),
          const Spacer(),
          Text(
            value,
            style: TextStyle(
              fontSize: highlight ? 26 : 18,
              fontWeight: FontWeight.w900,
              fontFamily: AppFonts.display,
              color: GameColors.outlineNavy,
            ),
          ),
        ],
      ),
    );
  }
}
