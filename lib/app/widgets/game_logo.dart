import 'package:material_ui/material_ui.dart';

import '../../game/widgets/outlined_text.dart';
import '../theme/game_colors.dart';
import '../theme/typography.dart';

/// Original text logo: "BLOCK BLAST" with each letter in a jewel colour and
/// a "CLASSIC PUZZLE" ribbon underneath.
class GameLogo extends StatelessWidget {
  const GameLogo({super.key, this.size = 48});

  /// Font size of the main words; everything scales from it.
  final double size;

  static const _letterColors = [
    GameColors.ruby,
    GameColors.amber,
    GameColors.topaz,
    GameColors.emerald,
    GameColors.aqua,
    GameColors.sapphire,
    GameColors.amethyst,
  ];

  Widget _word(String word, int colorOffset) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < word.length; i++)
        OutlinedText(
          word[i],
          fontSize: size,
          color: _letterColors[(i + colorOffset) % _letterColors.length],
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Block Blast Classic Puzzle',
      header: true,
      excludeSemantics: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _word('BLOCK', 0),
            _word('BLAST', 3),
            SizedBox(height: size * 0.12),
            DecoratedBox(
              decoration: BoxDecoration(
                color: GameColors.outlineNavy,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: size * 0.35,
                  vertical: size * 0.08,
                ),
                child: Text(
                  'CLASSIC PUZZLE',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: size * 0.3,
                    fontWeight: FontWeight.w900,
                    fontFamily: AppFonts.display,
                    letterSpacing: size * 0.06,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
