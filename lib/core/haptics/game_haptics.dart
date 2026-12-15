import 'package:flutter/services.dart';

import '../../data/repositories/settings_repository.dart';
import '../../game/logic/turn_resolver.dart';

/// Kinds of haptic feedback, mapped to Android's built-in patterns.
enum HapticKind { tick, light, medium, heavy }

typedef HapticPerformer = Future<void> Function(HapticKind kind);

Future<void> _systemHaptic(HapticKind kind) => switch (kind) {
  HapticKind.tick => HapticFeedback.selectionClick(), // ~10 ms tick
  HapticKind.light => HapticFeedback.lightImpact(),
  HapticKind.medium => HapticFeedback.mediumImpact(),
  HapticKind.heavy => HapticFeedback.heavyImpact(), // ~40 ms
};

/// Gentle vibration feedback; honours the Vibration setting immediately.
class GameHaptics {
  GameHaptics({required this.settings, HapticPerformer? perform})
    : _perform = perform ?? _systemHaptic;

  final SettingsRepository settings;
  final HapticPerformer _perform;

  void _go(HapticKind kind) {
    if (settings.value.vibration) _perform(kind);
  }

  void pickUp() => _go(HapticKind.tick);

  /// A power-up went off (Bomb blast, Shuffle).
  void powerUp() => _go(HapticKind.heavy);

  void placed(PlacementOutcome outcome) {
    if (outcome.lines.count >= 3 || outcome.isPerfectClear) {
      _go(HapticKind.heavy);
    } else if (outcome.clearedAny) {
      _go(HapticKind.medium);
    } else {
      _go(HapticKind.light);
    }
  }
}
