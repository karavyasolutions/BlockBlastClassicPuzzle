import '../models/board.dart';
import '../models/piece.dart';
import 'placement_validator.dart';

/// Exhaustive game-over test: every remaining piece at every origin. The
/// board is only 64 cells, so this is cheap.
abstract final class GameOverChecker {
  /// True when none of the remaining (non-null) [tray] pieces fits anywhere.
  /// An all-empty tray is not game over (a new set is about to be dealt).
  static bool isGameOver(Board board, Iterable<Piece?> tray) {
    final remaining = tray.whereType<Piece>().toList();
    if (remaining.isEmpty) return false;
    return !remaining.any(
      (p) => PlacementValidator.fitsAnywhere(board, p.shape),
    );
  }
}
