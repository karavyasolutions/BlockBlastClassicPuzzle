import '../../game/controllers/drag_controller.dart';

/// Player preferences. Immutable; change with [copyWith].
class GameSettings {
  const GameSettings({
    this.soundEffects = true,
    this.music = true,
    this.vibration = true,
    this.colorBlindSymbols = false,
    this.reduceEffects = false,
    this.showDropPreview = true,
    this.pieceLift = PieceLift.medium,
    this.blockThemeId = 'jewel',
  });

  final bool soundEffects;
  final bool music;
  final bool vibration;

  /// Draws a distinct symbol on each block colour.
  final bool colorBlindSymbols;

  /// Disables flashes, shake-like motion, heavy particles and ambient
  /// animation.
  final bool reduceEffects;
  final bool showDropPreview;
  final PieceLift pieceLift;

  /// Equipped block theme (cosmetic only).
  final String blockThemeId;

  GameSettings copyWith({
    bool? soundEffects,
    bool? music,
    bool? vibration,
    bool? colorBlindSymbols,
    bool? reduceEffects,
    bool? showDropPreview,
    PieceLift? pieceLift,
    String? blockThemeId,
  }) => GameSettings(
    soundEffects: soundEffects ?? this.soundEffects,
    music: music ?? this.music,
    vibration: vibration ?? this.vibration,
    colorBlindSymbols: colorBlindSymbols ?? this.colorBlindSymbols,
    reduceEffects: reduceEffects ?? this.reduceEffects,
    showDropPreview: showDropPreview ?? this.showDropPreview,
    pieceLift: pieceLift ?? this.pieceLift,
    blockThemeId: blockThemeId ?? this.blockThemeId,
  );

  @override
  bool operator ==(Object other) =>
      other is GameSettings &&
      other.soundEffects == soundEffects &&
      other.music == music &&
      other.vibration == vibration &&
      other.colorBlindSymbols == colorBlindSymbols &&
      other.reduceEffects == reduceEffects &&
      other.showDropPreview == showDropPreview &&
      other.pieceLift == pieceLift &&
      other.blockThemeId == blockThemeId;

  @override
  int get hashCode => Object.hash(
    soundEffects,
    music,
    vibration,
    colorBlindSymbols,
    reduceEffects,
    showDropPreview,
    pieceLift,
    blockThemeId,
  );
}
