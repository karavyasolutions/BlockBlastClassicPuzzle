import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/theme/game_colors.dart';
import '../models/piece.dart';
import 'piece_view.dart';
import '../rendering/block_theme.dart';

/// Raw pointer events for a tray slot (down, move, up, cancel).
typedef SlotPointerHandler = void Function(int slot, PointerEvent event);

/// Bottom tray with three equal, centred slots. A `null` entry is a slot
/// whose piece has already been used.
///
/// The whole slot (not just the piece's visible blocks) is the touch target,
/// which gives generous margins around small pieces.
class PieceTray extends StatelessWidget {
  const PieceTray({
    super.key,
    required this.pieces,
    required this.maxCellSize,
    this.hiddenSlot,
    this.pieceKeys,
    this.onSlotPointer,
    this.palette,
  });

  /// Largest shape extent in cells; every slot reserves room for it so all
  /// pieces share one scale and never overflow.
  static const int maxShapeExtent = 5;

  final List<Piece?> pieces;

  /// Upper bound for tray cell size (typically a fraction of board cells).
  final double maxCellSize;

  /// Slot whose piece is being dragged; it keeps its layout but is invisible.
  final int? hiddenSlot;

  /// Optional keys for each slot's piece, to locate return-animation targets.
  final List<GlobalKey>? pieceKeys;

  final SlotPointerHandler? onSlotPointer;

  /// Block theme; defaults to the app's active theme ([BlockThemeScope]).
  final BlockTheme? palette;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: (palette ?? BlockThemeScope.of(context)).tray,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: GameColors.outlineNavy.withValues(alpha: 0.12),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          const pad = 8.0;
          final slotWidth = constraints.maxWidth / pieces.length;
          final cell = math.max(
            0.0,
            math.min(
              maxCellSize,
              math.min(
                (slotWidth - pad * 2) / maxShapeExtent,
                (constraints.maxHeight - pad * 2) / 3,
              ),
            ),
          );
          return Row(
            children: [
              for (var i = 0; i < pieces.length; i++)
                Expanded(child: _slot(i, cell)),
            ],
          );
        },
      ),
    );
  }

  Widget _slot(int i, double cell) {
    final piece = pieces[i];
    Widget content = piece == null
        ? const SizedBox.shrink()
        : Opacity(
            opacity: i == hiddenSlot ? 0 : 1,
            child: PieceView(
              key: pieceKeys?[i] ?? ValueKey(piece.id),
              piece: piece,
              cellSize: cell,
              palette: palette,
            ),
          );
    content = Center(child: content);
    final handler = onSlotPointer;
    if (handler == null) return content;
    // Listener (not a gesture recogniser) so pickup is immediate and the
    // drag keeps receiving this pointer's events after it leaves the tray.
    return Semantics(
      label: piece == null ? 'Empty tray slot' : '${piece.shape.name} piece',
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (e) => handler(i, e),
        onPointerMove: (e) => handler(i, e),
        onPointerUp: (e) => handler(i, e),
        onPointerCancel: (e) => handler(i, e),
        child: content,
      ),
    );
  }
}
