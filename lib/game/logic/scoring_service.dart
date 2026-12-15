/// Combo progress carried between placements.
///
/// Rule: each placement that clears at least one line extends the streak
/// (multiplier ×1, ×2, … capped at ×[ScoringService.maxComboMultiplier]).
/// Placements that clear nothing are "misses"; the streak survives up to
/// two misses in a row and resets on the third
/// ([ScoringService.comboMissLimit]).
class ComboState {
  const ComboState({this.streak = 0, this.misses = 0});

  static const none = ComboState();

  /// Number of clearing placements in the current combo (0 = no combo).
  final int streak;

  /// Non-clearing placements since the last clear in this combo.
  final int misses;

  /// Multiplier the *last* clear in this combo used (1 when no combo).
  int get multiplier =>
      streak.clamp(1, ScoringService.maxComboMultiplier).toInt();

  bool get isActive => streak > 0;

  @override
  bool operator ==(Object other) =>
      other is ComboState && other.streak == streak && other.misses == misses;

  @override
  int get hashCode => Object.hash(streak, misses);

  @override
  String toString() => 'ComboState(streak: $streak, misses: $misses)';
}

/// Points awarded for one placement, itemised for feedback and tests.
class ScoreBreakdown {
  const ScoreBreakdown({
    required this.placementPoints,
    required this.baseLinePoints,
    required this.multiplier,
    required this.perfectClearBonus,
    required this.comboAfter,
  });

  /// 1 point per block placed.
  final int placementPoints;

  /// 10 × lines × lines, before the combo multiplier.
  final int baseLinePoints;

  /// Combo multiplier applied to line points (1 when nothing cleared).
  final int multiplier;

  final int perfectClearBonus;

  /// Combo state to carry into the next placement.
  final ComboState comboAfter;

  int get linePoints => baseLinePoints * multiplier;

  int get total => placementPoints + linePoints + perfectClearBonus;
}

/// Pure scoring rules. All tunable values live here.
///
/// Calculation order (single documented rule):
///   1. placement points (1 per block)
///   2. base line points = 10 × lines²
///   3. line points × combo multiplier
///   4. + perfect-clear bonus (not multiplied)
abstract final class ScoringService {
  static const int pointsPerBlock = 1;
  static const int lineUnit = 10;
  static const int maxComboMultiplier = 8;
  static const int comboMissLimit = 3;
  static const int perfectClearPoints = 300;

  /// 1 → 10, 2 → 40, 3 → 90, 4 → 160.
  static int baseLinePoints(int lines) => lineUnit * lines * lines;

  static ScoreBreakdown score({
    required int blocksPlaced,
    required int linesCleared,
    required ComboState combo,
    required bool boardEmptyAfter,
  }) {
    if (blocksPlaced <= 0) throw ArgumentError.value(blocksPlaced);
    if (linesCleared < 0) throw ArgumentError.value(linesCleared);

    final ComboState comboAfter;
    final int multiplier;
    if (linesCleared > 0) {
      comboAfter = ComboState(streak: combo.streak + 1);
      multiplier = comboAfter.multiplier;
    } else {
      final misses = combo.misses + 1;
      comboAfter = (!combo.isActive || misses >= comboMissLimit)
          ? ComboState.none
          : ComboState(streak: combo.streak, misses: misses);
      multiplier = 1;
    }

    return ScoreBreakdown(
      placementPoints: blocksPlaced * pointsPerBlock,
      baseLinePoints: baseLinePoints(linesCleared),
      multiplier: multiplier,
      perfectClearBonus: (linesCleared > 0 && boardEmptyAfter)
          ? perfectClearPoints
          : 0,
      comboAfter: comboAfter,
    );
  }
}
