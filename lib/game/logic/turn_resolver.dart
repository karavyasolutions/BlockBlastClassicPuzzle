import '../models/board.dart';
import '../models/grid_point.dart';
import '../models/jewel_color.dart';
import '../models/piece.dart';
import 'line_clear_service.dart';
import 'placement_validator.dart';
import 'scoring_service.dart';

/// Everything that happened in one placement: used to update state and to
/// drive line-clear feedback.
class PlacementOutcome {
  const PlacementOutcome({
    required this.piece,
    required this.origin,
    required this.lines,
    required this.clearedCells,
    required this.score,
  });

  final Piece piece;
  final GridPoint origin;
  final CompletedLines lines;

  /// Cells removed by the clear, with the colour each had (for effects).
  final Map<GridPoint, JewelColor> clearedCells;

  final ScoreBreakdown score;

  bool get clearedAny => !lines.isEmpty;
  bool get isPerfectClear => score.perfectClearBonus > 0;
}

class TurnResult {
  const TurnResult({required this.board, required this.outcome});

  final Board board;
  final PlacementOutcome outcome;
}

/// Pure placement pipeline: place → find lines → clear their union → score.
abstract final class TurnResolver {
  /// Throws [StateError] if the move is illegal (callers validate first).
  static TurnResult resolve({
    required Board board,
    required Piece piece,
    required GridPoint origin,
    required ComboState combo,
  }) {
    final placed = PlacementValidator.place(board, piece, origin);
    final lines = LineClearService.findCompleted(placed);
    final clearedCells = {
      for (final p in lines.cells(placed)) p: placed.cellAt(p.x, p.y)!,
    };
    final after = LineClearService.clear(placed, lines);
    final score = ScoringService.score(
      blocksPlaced: piece.shape.blockCount,
      linesCleared: lines.count,
      combo: combo,
      boardEmptyAfter: after.isEmpty,
    );
    return TurnResult(
      board: after,
      outcome: PlacementOutcome(
        piece: piece,
        origin: origin,
        lines: lines,
        clearedCells: clearedCells,
        score: score,
      ),
    );
  }
}
