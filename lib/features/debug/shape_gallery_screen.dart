import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/game_colors.dart';
import '../../game/models/jewel_color.dart';
import '../../game/models/piece.dart';
import '../../game/models/piece_catalogue.dart';
import '../../game/widgets/piece_view.dart';

/// Development screen that renders all 16 catalogue shapes with their IDs,
/// size groups and cell coordinates, for visual verification.
class ShapeGalleryScreen extends StatelessWidget {
  const ShapeGalleryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final shapes = PieceCatalogue.all;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Shape gallery'),
        backgroundColor: GameColors.backgroundTop,
      ),
      body: DecoratedBox(
        decoration: AppTheme.backgroundDecoration,
        child: GridView.builder(
          padding: const EdgeInsets.all(12),
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 220,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 0.8,
          ),
          itemCount: shapes.length,
          itemBuilder: (context, i) {
            final shape = shapes[i];
            final piece = Piece(
              id: i,
              shape: shape,
              color: JewelColor.values[i % JewelColor.values.length],
            );
            return Card(
              color: GameColors.trayCard,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  children: [
                    Text(
                      '${i + 1}. ${shape.name}',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                      textAlign: TextAlign.center,
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: PieceView(piece: piece, cellSize: 22),
                        ),
                      ),
                    ),
                    Text(
                      '${shape.id} · ${shape.sizeGroup.name} · '
                      '${shape.blockCount} blocks',
                      style: const TextStyle(fontSize: 11),
                    ),
                    Text(
                      shape.cells.join(' '),
                      style: const TextStyle(fontSize: 10),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
