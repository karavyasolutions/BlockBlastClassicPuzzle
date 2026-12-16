import 'package:material_ui/material_ui.dart';

import '../../app/theme/game_colors.dart';
import '../models/jewel_color.dart';

/// How blocks are drawn (see `BlockPainting`).
enum BlockStyle { jewel, candy, wood, neon, bubble, galaxy, gold }

/// Decoration drawn on the board behind the slots.
enum BoardDecor { none, bubbles, stars }

/// A cosmetic block theme: colours for the seven block identities, board
/// colours and drawing style. Never affects game rules.
class BlockTheme {
  const BlockTheme({
    required this.id,
    required this.name,
    required this.style,
    required this.colors,
    required this.boardTop,
    required this.boardBottom,
    required this.emptySlot,
    required this.outline,
    this.tray = const Color(0xCCFFFFFF),
    this.decor = BoardDecor.none,
    this.showSymbols = false,
  });

  /// Stable ID, saved in settings — never rename.
  final String id;
  final String name;
  final BlockStyle style;
  final Map<JewelColor, Color> colors;
  final Color boardTop;
  final Color boardBottom;
  final Color emptySlot;
  final Color outline;

  /// Background of the piece tray, so pieces read well in every theme.
  final Color tray;

  /// Board background decoration (shows through see-through empty slots).
  final BoardDecor decor;

  /// Colour-blind mode: a distinct symbol on every block colour.
  final bool showSymbols;

  Color operator [](JewelColor color) => colors[color]!;

  BlockTheme withSymbols(bool show) => show == showSymbols
      ? this
      : BlockTheme(
          id: id,
          name: name,
          style: style,
          colors: colors,
          boardTop: boardTop,
          boardBottom: boardBottom,
          emptySlot: emptySlot,
          outline: outline,
          tray: tray,
          decor: decor,
          showSymbols: show,
        );

  @override
  bool operator ==(Object other) =>
      other is BlockTheme && other.id == id && other.showSymbols == showSymbols;

  @override
  int get hashCode => Object.hash(id, showSymbols);

  static const jewel = BlockTheme(
    id: 'jewel',
    name: 'Jewel',
    style: BlockStyle.jewel,
    colors: {
      JewelColor.ruby: GameColors.ruby,
      JewelColor.amber: GameColors.amber,
      JewelColor.topaz: GameColors.topaz,
      JewelColor.emerald: GameColors.emerald,
      JewelColor.aqua: GameColors.aqua,
      JewelColor.sapphire: GameColors.sapphire,
      JewelColor.amethyst: GameColors.amethyst,
    },
    boardTop: Color(0xFF26306A),
    boardBottom: GameColors.board,
    emptySlot: GameColors.emptySlot,
    outline: GameColors.outlineNavy,
  );

  static const candy = BlockTheme(
    id: 'candy',
    name: 'Candy',
    style: BlockStyle.candy,
    colors: {
      JewelColor.ruby: Color(0xFFFF5C8A),
      JewelColor.amber: Color(0xFFFF9E4A),
      JewelColor.topaz: Color(0xFFFFD84D),
      JewelColor.emerald: Color(0xFF6FDB6F),
      JewelColor.aqua: Color(0xFF4FE0D2),
      JewelColor.sapphire: Color(0xFF5AA9FF),
      JewelColor.amethyst: Color(0xFFC07BFF),
    },
    boardTop: Color(0xFF6B3A8C),
    boardBottom: Color(0xFF4E2A6E),
    emptySlot: Color(0xFF6E4290),
    outline: Color(0xFF3B1E52),
  );

  static const wood = BlockTheme(
    id: 'wood',
    name: 'Wood',
    style: BlockStyle.wood,
    colors: {
      JewelColor.ruby: Color(0xFFD9634F),
      JewelColor.amber: Color(0xFFE39A45),
      JewelColor.topaz: Color(0xFFE8C45A),
      JewelColor.emerald: Color(0xFF7DB05A),
      JewelColor.aqua: Color(0xFF4FAE9F),
      JewelColor.sapphire: Color(0xFF5A8FCB),
      JewelColor.amethyst: Color(0xFF9A73C2),
    },
    boardTop: Color(0xFF7A4B26),
    boardBottom: Color(0xFF5E381B),
    emptySlot: Color(0xFF8C5A31),
    outline: Color(0xFF3E240F),
  );

  static const neon = BlockTheme(
    id: 'neon',
    name: 'Neon',
    style: BlockStyle.neon,
    colors: {
      JewelColor.ruby: Color(0xFFFF4D6D),
      JewelColor.amber: Color(0xFFFF9A3C),
      JewelColor.topaz: Color(0xFFFFE53B),
      JewelColor.emerald: Color(0xFF3BFF8A),
      JewelColor.aqua: Color(0xFF2BF5E8),
      JewelColor.sapphire: Color(0xFF4DA3FF),
      JewelColor.amethyst: Color(0xFFC86BFF),
    },
    boardTop: Color(0xFF1A1440),
    boardBottom: Color(0xFF0F0B2B),
    emptySlot: Color(0xFF241D52),
    outline: Color(0xFF0A0820),
    tray: Color(0xEE1A1440),
  );

  /// Bubbly underwater theme.
  static const ocean = BlockTheme(
    id: 'ocean',
    name: 'Ocean',
    style: BlockStyle.bubble,
    colors: {
      JewelColor.ruby: Color(0xFFFF6F7D),
      JewelColor.amber: Color(0xFFFFA552),
      JewelColor.topaz: Color(0xFFFFE066),
      JewelColor.emerald: Color(0xFF5BE39A),
      JewelColor.aqua: Color(0xFF7AF4FF),
      JewelColor.sapphire: Color(0xFF8FB8FF),
      JewelColor.amethyst: Color(0xFFD69BFF),
    },
    boardTop: Color(0xFF1386B8),
    boardBottom: Color(0xFF0A4F7E),
    emptySlot: Color(0x99063F66),
    outline: Color(0xFF063A5C),
    decor: BoardDecor.bubbles,
  );

  /// Starry space theme.
  static const galaxy = BlockTheme(
    id: 'galaxy',
    name: 'Galaxy',
    style: BlockStyle.galaxy,
    colors: {
      JewelColor.ruby: Color(0xFFFF5C93),
      JewelColor.amber: Color(0xFFFFA45C),
      JewelColor.topaz: Color(0xFFFFE15C),
      JewelColor.emerald: Color(0xFF52EFA4),
      JewelColor.aqua: Color(0xFF52DEFF),
      JewelColor.sapphire: Color(0xFF7D8BFF),
      JewelColor.amethyst: Color(0xFFD27DFF),
    },
    boardTop: Color(0xFF2A2170),
    boardBottom: Color(0xFF0D0B2E),
    emptySlot: Color(0x88151345),
    outline: Color(0xFF0A0826),
    tray: Color(0xEE1C1850),
    decor: BoardDecor.stars,
  );

  /// Gemstones set in gold — the most premium look.
  static const gold = BlockTheme(
    id: 'gold',
    name: 'Gold',
    style: BlockStyle.gold,
    colors: {
      JewelColor.ruby: Color(0xFFE8195F),
      JewelColor.amber: Color(0xFFFF8A00),
      JewelColor.topaz: Color(0xFFFFD000),
      JewelColor.emerald: Color(0xFF00B86B),
      JewelColor.aqua: Color(0xFF00C9CF),
      JewelColor.sapphire: Color(0xFF2F62FF),
      JewelColor.amethyst: Color(0xFFA03BFF),
    },
    boardTop: Color(0xFF7A1735),
    boardBottom: Color(0xFF4B0B20),
    emptySlot: Color(0xFF8A2545),
    outline: Color(0xFF6B4700),
  );

  /// In Shop order (cheapest first).
  static const all = [jewel, candy, wood, neon, ocean, galaxy, gold];

  static BlockTheme byId(String id) =>
      all.firstWhere((t) => t.id == id, orElse: () => jewel);
}

/// Provides the active [BlockTheme] to everything that draws blocks.
class BlockThemeScope extends InheritedWidget {
  const BlockThemeScope({super.key, required this.theme, required super.child});

  final BlockTheme theme;

  /// The active theme, or [BlockTheme.jewel] when no scope is present.
  static BlockTheme of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<BlockThemeScope>()?.theme ??
      BlockTheme.jewel;

  @override
  bool updateShouldNotify(BlockThemeScope oldWidget) =>
      oldWidget.theme != theme;
}
