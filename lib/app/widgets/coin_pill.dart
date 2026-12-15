import 'package:material_ui/material_ui.dart';

import '../theme/game_colors.dart';
import '../theme/typography.dart';

/// A shiny gold coin, used wherever coins are shown.
class CoinIcon extends StatelessWidget {
  const CoinIcon({super.key, this.size = 24});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const RadialGradient(
          center: Alignment(-0.3, -0.4),
          colors: [Color(0xFFFFF0A0), GameColors.topaz, GameColors.amber],
          stops: [0, 0.55, 1],
        ),
        border: Border.all(color: GameColors.outlineNavy, width: size / 12),
      ),
      alignment: Alignment.center,
      child: Text(
        '¢',
        style: TextStyle(
          fontFamily: AppFonts.display,
          fontWeight: FontWeight.w700,
          fontSize: size * 0.55,
          height: 1,
          color: const Color(0xFFB86A00),
        ),
      ),
    );
  }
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
