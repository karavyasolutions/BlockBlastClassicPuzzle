import 'turn_resolver.dart';

/// Friendly, encouraging words for clear feedback. Never shaming.
abstract final class FeedbackText {
  /// Headline for a placement that cleared lines, or `null` if none cleared.
  static String? headline(PlacementOutcome outcome) {
    if (!outcome.clearedAny) return null;
    if (outcome.isPerfectClear) return 'Perfect!';
    return switch (outcome.lines.count) {
      1 => 'Nice!',
      2 => 'Great!',
      3 => 'Awesome!',
      _ => 'Superb!',
    };
  }

  /// Whether this clear deserves the stronger celebration (3+ lines or a
  /// perfect clear).
  static bool isBigClear(PlacementOutcome outcome) =>
      outcome.lines.count >= 3 || outcome.isPerfectClear;
}
