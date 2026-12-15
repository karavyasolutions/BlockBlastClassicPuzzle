import 'package:material_ui/material_ui.dart';

import '../../app/theme/game_colors.dart';
import '../../app/widgets/block_buddy.dart';
import '../../app/widgets/joy_button.dart';
import '../../game/models/jewel_color.dart';
import '../../game/widgets/outlined_text.dart';
import '../../app/theme/typography.dart';

/// Pause card over the dimmed, frozen board. The game itself stays alive
/// underneath, so Resume restores the exact state.
class PauseOverlay extends StatelessWidget {
  const PauseOverlay({
    super.key,
    required this.score,
    required this.bestScore,
    required this.onResume,
    required this.onRestart,
    this.onHome,
  });

  /// Above this score, Restart asks for confirmation first.
  static const int confirmRestartAbove = 500;

  final int score;
  final int bestScore;
  final VoidCallback onResume;
  final VoidCallback onRestart;

  /// `null` hides Home (e.g. when there is no screen to return to).
  final VoidCallback? onHome;

  Future<void> _restart(BuildContext context) async {
    if (score > confirmRestartAbove) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => _ConfirmRestartDialog(score: score),
      );
      if (confirmed != true) return;
    }
    onRestart();
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: GameColors.outlineNavy.withValues(alpha: 0.55),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: _Card(
                children: [
                  const BlockBuddy(
                    size: 64,
                    mood: BuddyMood.sleepy,
                    color: JewelColor.sapphire,
                    animate: false,
                  ),
                  const SizedBox(height: 8),
                  const OutlinedText(
                    'PAUSED',
                    fontSize: 36,
                    color: GameColors.sapphire,
                  ),
                  const Text(
                    'Taking a little break!',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  _ScoreLine(score: score, best: bestScore),
                  const SizedBox(height: 20),
                  JoyButton(
                    key: const ValueKey('resume'),
                    label: 'RESUME',
                    icon: Icons.play_arrow_rounded,
                    onPressed: onResume,
                  ),
                  const SizedBox(height: 12),
                  JoyButton(
                    key: const ValueKey('restart'),
                    label: 'RESTART',
                    icon: Icons.refresh_rounded,
                    color: GameColors.amber,
                    height: 56,
                    fontSize: 18,
                    onPressed: () => _restart(context),
                  ),
                  if (onHome != null) ...[
                    const SizedBox(height: 12),
                    JoyButton(
                      key: const ValueKey('home'),
                      label: 'HOME',
                      icon: Icons.home_rounded,
                      color: GameColors.sapphire,
                      height: 56,
                      fontSize: 18,
                      onPressed: onHome,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: GameColors.outlineNavy, width: 3),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
        child: Column(mainAxisSize: MainAxisSize.min, children: children),
      ),
    );
  }
}

class _ScoreLine extends StatelessWidget {
  const _ScoreLine({required this.score, required this.best});

  final int score;
  final int best;

  @override
  Widget build(BuildContext context) {
    const label = TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w800,
      letterSpacing: 1.2,
      color: GameColors.outlineNavy,
    );
    const value = TextStyle(
      fontSize: 28,
      fontWeight: FontWeight.w900,
      fontFamily: AppFonts.display,
      color: GameColors.outlineNavy,
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        Column(
          children: [
            const Text('SCORE', style: label),
            Text('$score', key: const ValueKey('pause-score'), style: value),
          ],
        ),
        Column(
          children: [
            const Row(
              children: [
                Icon(
                  Icons.emoji_events_rounded,
                  color: GameColors.amber,
                  size: 16,
                ),
                SizedBox(width: 4),
                Text('BEST', style: label),
              ],
            ),
            Text('$best', style: value),
          ],
        ),
      ],
    );
  }
}

class _ConfirmRestartDialog extends StatelessWidget {
  const _ConfirmRestartDialog({required this.score});

  final int score;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
        side: const BorderSide(color: GameColors.outlineNavy, width: 3),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Start over?',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                fontFamily: AppFonts.display,
                color: GameColors.outlineNavy,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'You’re doing great with $score points! '
              'Restarting will end this game.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: GameColors.outlineNavy,
              ),
            ),
            const SizedBox(height: 20),
            JoyButton(
              key: const ValueKey('keep-playing'),
              label: 'KEEP PLAYING',
              height: 56,
              fontSize: 18,
              onPressed: () => Navigator.of(context).pop(false),
            ),
            const SizedBox(height: 12),
            JoyButton(
              key: const ValueKey('confirm-restart'),
              label: 'RESTART',
              color: GameColors.amber,
              height: 56,
              fontSize: 18,
              onPressed: () => Navigator.of(context).pop(true),
            ),
          ],
        ),
      ),
    );
  }
}
