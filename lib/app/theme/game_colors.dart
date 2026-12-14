import 'package:material_ui/material_ui.dart';

import '../../game/models/jewel_color.dart';

/// Base palette from the design document plus the bright app backdrop.
abstract final class GameColors {
  static const ruby = Color(0xFFFF6B6B);
  static const amber = Color(0xFFFF9F1C);
  static const topaz = Color(0xFFFFD23F);
  static const emerald = Color(0xFF5CCB5F);
  static const aqua = Color(0xFF20C9B0);
  static const sapphire = Color(0xFF3D8BFD);
  static const amethyst = Color(0xFF9B6BF2);

  static const board = Color(0xFF1E2650);
  static const outlineNavy = Color(0xFF1B2A49);
  static const emptySlot = Color(0xFF2A3466);

  /// Invalid-drop ghost treatment.
  static const invalid = Color(0xFFE53950);

  /// "Line ready" highlight on cells a drop would complete.
  static const lineGlow = Color(0xFFFFF3B0);

  /// Soft, cheerful background gradient stops (sky → lilac → blush).
  static const backgroundTop = Color(0xFFAEE2FF);
  static const backgroundMiddle = Color(0xFFDCD6FF);
  static const backgroundBottom = Color(0xFFFFE1EC);

  static const trayCard = Color(0xCCFFFFFF);
}

/// Maps domain jewel colours to on-screen colours. Phase 6 themes (Candy,
/// Wood, Neon) will provide alternative instances of this class.
class JewelPalette {
  const JewelPalette(this._colors);

  static const jewel = JewelPalette({
    JewelColor.ruby: GameColors.ruby,
    JewelColor.amber: GameColors.amber,
    JewelColor.topaz: GameColors.topaz,
    JewelColor.emerald: GameColors.emerald,
    JewelColor.aqua: GameColors.aqua,
    JewelColor.sapphire: GameColors.sapphire,
    JewelColor.amethyst: GameColors.amethyst,
  });

  final Map<JewelColor, Color> _colors;

  Color operator [](JewelColor color) => _colors[color]!;
}
