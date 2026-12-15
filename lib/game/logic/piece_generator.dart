import 'dart:math';

import '../models/board.dart';
import '../models/grid_point.dart';
import '../models/jewel_color.dart';
import '../models/piece.dart';
import '../models/piece_catalogue.dart';
import '../models/piece_shape.dart';
import 'line_clear_service.dart';
import 'placement_validator.dart';

/// All tunable generator values in one place.
abstract final class GeneratorTuning {
  /// Below this occupancy, large pieces are favoured.
  static const double lowOccupancy = 0.40;

  /// Above this occupancy, small and line-completing pieces are favoured.
  static const double highOccupancy = 0.65;

  static const double largeBoostWhenEmpty = 1.8;
  static const double smallBoostWhenFull = 2.5;
  static const double largeDampWhenFull = 0.35;
  static const double lineCompleterBoostWhenFull = 2.0;

  /// Awkward shapes ramp from ×1 at [rampStartScore] to
  /// ×[awkwardMaxBoost] at [rampFullScore].
  static const int rampStartScore = 3000;
  static const int rampFullScore = 10000;
  static const double awkwardMaxBoost = 2.0;

  /// Families (every direction) that count as awkward.
  static const Set<String> awkwardFamilies = {'zigzag', 's', 'big_square'};

  /// Base weight per family; families not listed weigh 1. The single box
  /// fits anywhere, so it is kept rare to avoid making the game too easy.
  static const Map<String, double> familyWeights = {'single': 0.5};

  /// Random sets tried before falling back to a known-safe set.
  static const int maxAttempts = 40;
}

/// Weighted, fairness-checked tray generator.
///
/// Guarantees, at the start of every turn, that at least one generated piece
/// has a legal placement whenever any catalogue shape can still fit. Prefers
/// sets where all three pieces fit. Never loops unboundedly.
///
/// Deterministic for a given [Random] seed and inputs, so Daily mode can
/// share a sequence.
class PieceGenerator {
  PieceGenerator({Random? random}) : _random = random ?? Random();

  /// Generator seeded from a calendar date (for Daily mode): the same date
  /// always yields the same sequence for the same moves.
  factory PieceGenerator.forDate(DateTime date) =>
      PieceGenerator(random: Random(dateSeed(date)));

  static int dateSeed(DateTime date) =>
      date.year * 10000 + date.month * 100 + date.day;

  final Random _random;

  /// Exposed for debug tools that need randomness from the same source.
  Random get random => _random;

  /// Weight of [shape] before board/score modifiers: its family's weight
  /// shared equally between the family's directions, so a piece with four
  /// directions appears as often as one with a single direction.
  static double baseWeight(PieceShape shape) =>
      (GeneratorTuning.familyWeights[shape.family] ?? 1.0) /
      PieceCatalogue.familySize(shape);

  /// Relative weight of every shape for this [board] and [score].
  static Map<PieceShape, double> weightsFor(Board board, int score) {
    final occupancy = board.occupancy;
    final ramp =
        ((score - GeneratorTuning.rampStartScore) /
                (GeneratorTuning.rampFullScore -
                    GeneratorTuning.rampStartScore))
            .clamp(0.0, 1.0);
    final awkwardBoost = 1 + (GeneratorTuning.awkwardMaxBoost - 1) * ramp;

    return {
      for (final shape in PieceCatalogue.all)
        shape: _weight(shape, board, occupancy, awkwardBoost),
    };
  }

  static double _weight(
    PieceShape shape,
    Board board,
    double occupancy,
    double awkwardBoost,
  ) {
    var w = baseWeight(shape);
    if (occupancy < GeneratorTuning.lowOccupancy) {
      if (shape.sizeGroup == SizeGroup.large) {
        w *= GeneratorTuning.largeBoostWhenEmpty;
      }
    } else if (occupancy > GeneratorTuning.highOccupancy) {
      switch (shape.sizeGroup) {
        case SizeGroup.small:
          w *= GeneratorTuning.smallBoostWhenFull;
        case SizeGroup.large:
          w *= GeneratorTuning.largeDampWhenFull;
        case SizeGroup.medium:
          break;
      }
      if (canCompleteLine(board, shape)) {
        w *= GeneratorTuning.lineCompleterBoostWhenFull;
      }
    }
    if (GeneratorTuning.awkwardFamilies.contains(shape.family)) {
      w *= awkwardBoost;
    }
    return w;
  }

  /// Whether [shape] has some legal placement that completes a line.
  static bool canCompleteLine(Board board, PieceShape shape) {
    for (var y = 0; y <= board.height - shape.height; y++) {
      for (var x = 0; x <= board.width - shape.width; x++) {
        final origin = GridPoint(x, y);
        if (!PlacementValidator.canPlace(board, shape, origin)) continue;
        final dummy = Piece(id: -1, shape: shape, color: JewelColor.ruby);
        final after = PlacementValidator.place(board, dummy, origin);
        if (!LineClearService.findCompleted(after).isEmpty) return true;
      }
    }
    return false;
  }

  /// Generates the next [count] pieces with IDs starting at [firstId].
  List<Piece> nextSet({
    required Board board,
    required int score,
    required int firstId,
    int count = 3,
  }) {
    final shapes = _chooseShapes(board, score, count);
    return [
      for (var i = 0; i < shapes.length; i++)
        Piece(
          id: firstId + i,
          shape: shapes[i],
          color: JewelColor.values[_random.nextInt(JewelColor.values.length)],
        ),
    ];
  }

  List<PieceShape> _chooseShapes(Board board, int score, int count) {
    final weights = weightsFor(board, score);
    final fits = {
      for (final s in PieceCatalogue.all)
        s: PlacementValidator.fitsAnywhere(board, s),
    };

    List<PieceShape>? best;
    var bestFitCount = -1;
    for (var attempt = 0; attempt < GeneratorTuning.maxAttempts; attempt++) {
      final set = [for (var i = 0; i < count; i++) _pick(weights)];
      final fitCount = set.where((s) => fits[s]!).length;
      if (fitCount == count) return set;
      if (fitCount > bestFitCount) {
        best = set;
        bestFitCount = fitCount;
      }
    }
    if (bestFitCount > 0) return best!;
    return _fallbackSet(fits, count);
  }

  /// Known-safe fallback: fitting shapes, smallest first. If nothing in the
  /// catalogue fits, the board is genuinely full and game over follows.
  List<PieceShape> _fallbackSet(Map<PieceShape, bool> fits, int count) {
    final fitting = PieceCatalogue.all.where((s) => fits[s]!).toList()
      ..sort((a, b) => a.blockCount.compareTo(b.blockCount));
    if (fitting.isEmpty) {
      return [for (var i = 0; i < count; i++) PieceCatalogue.domino];
    }
    return [
      for (var i = 0; i < count; i++)
        fitting[_random.nextInt(min(fitting.length, 4))],
    ];
  }

  PieceShape _pick(Map<PieceShape, double> weights) {
    final total = weights.values.fold(0.0, (a, b) => a + b);
    var r = _random.nextDouble() * total;
    for (final entry in weights.entries) {
      r -= entry.value;
      if (r < 0) return entry.key;
    }
    return weights.keys.last;
  }
}
