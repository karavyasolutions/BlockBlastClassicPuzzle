import 'package:material_ui/material_ui.dart';

import '../../app/theme/typography.dart';
import '../models/jewel_color.dart';
import '../models/piece.dart';
import '../models/piece_catalogue.dart';
import '../rendering/block_theme.dart';
import 'piece_view.dart';

/// Preview of a block theme: its board colours with three sample pieces
/// and the theme's name. Used by Settings and the Shop.
class ThemeSwatch extends StatelessWidget {
  const ThemeSwatch({super.key, required this.theme, this.dimmed = false});

  final BlockTheme theme;

  /// Fades the pieces (e.g. for a locked theme).
  final bool dimmed;

  static final _pieces = [
    Piece(id: 0, shape: PieceCatalogue.tPiece, color: JewelColor.ruby),
    Piece(id: 1, shape: PieceCatalogue.square, color: JewelColor.sapphire),
    Piece(id: 2, shape: PieceCatalogue.lPiece, color: JewelColor.topaz),
  ];

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [theme.boardTop, theme.boardBottom],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          children: [
            Expanded(
              child: Opacity(
                opacity: dimmed ? 0.55 : 1,
                child: FittedBox(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (final (i, piece) in _pieces.indexed) ...[
                        if (i > 0) const SizedBox(width: 6),
                        PieceView(piece: piece, cellSize: 18, palette: theme),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              theme.name,
              style: const TextStyle(
                fontFamily: AppFonts.display,
                fontWeight: FontWeight.w700,
                fontSize: 18,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
