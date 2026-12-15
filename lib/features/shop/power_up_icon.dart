import 'package:material_ui/material_ui.dart';

import '../../app/theme/game_colors.dart';
import '../../game/models/power_up.dart';

/// Round, colourful badge for a power-up.
class PowerUpIcon extends StatelessWidget {
  const PowerUpIcon({super.key, required this.powerUp, this.size = 56});

  final PowerUp powerUp;
  final double size;

  static Color colorOf(PowerUp p) => switch (p) {
    PowerUp.bomb => GameColors.ruby,
    PowerUp.shuffle => GameColors.aqua,
  };

  static IconData iconOf(PowerUp p) => switch (p) {
    PowerUp.bomb => Icons.local_fire_department_rounded,
    PowerUp.shuffle => Icons.shuffle_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final color = colorOf(powerUp);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: const Alignment(-0.3, -0.4),
          colors: [Color.lerp(color, Colors.white, 0.45)!, color],
        ),
        border: Border.all(color: GameColors.outlineNavy, width: size / 18),
      ),
      child: Icon(iconOf(powerUp), color: Colors.white, size: size * 0.55),
    );
  }
}
