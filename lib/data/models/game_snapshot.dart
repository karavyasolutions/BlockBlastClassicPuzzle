import '../../game/logic/scoring_service.dart';
import '../../game/models/board.dart';
import '../../game/models/game_mode.dart';
import '../../game/models/grid_point.dart';
import '../../game/models/jewel_color.dart';
import '../../game/models/piece.dart';
import '../../game/models/piece_catalogue.dart';
import '../../game/models/power_up.dart';

/// Serialisable state of an in-progress game.
///
/// Versioned: [fromJson] returns `null` for unknown versions or malformed
/// data, so a bad save can never crash the app — the player just starts a
/// fresh game. Add migrations in [fromJson] when the version is bumped.
class GameSnapshot {
  const GameSnapshot({
    required this.mode,
    required this.board,
    required this.tray,
    required this.score,
    required this.linesCleared,
    required this.combo,
    required this.nextPieceId,
    this.usedPowerUps = const {},
  });

  static const int schemaVersion = 1;

  final GameMode mode;
  final Board board;
  final List<Piece?> tray;
  final int score;
  final int linesCleared;
  final ComboState combo;
  final int nextPieceId;

  /// Power-ups already used in this game (each is once per game).
  final Set<PowerUp> usedPowerUps;

  Map<String, Object?> toJson() => {
    'v': schemaVersion,
    'mode': mode.storageKey,
    'w': board.width,
    'h': board.height,
    'cells': [
      for (var y = 0; y < board.height; y++)
        for (var x = 0; x < board.width; x++) board.cellAt(x, y)?.name,
    ],
    'tray': [
      for (final p in tray)
        p == null
            ? null
            : {'id': p.id, 'shape': p.shape.id, 'color': p.color.name},
    ],
    'score': score,
    'lines': linesCleared,
    'comboStreak': combo.streak,
    'comboMisses': combo.misses,
    'nextId': nextPieceId,
    'powerUps': [for (final p in usedPowerUps) p.id],
  };

  static GameSnapshot? fromJson(Object? json) {
    try {
      if (json is! Map) return null;
      if (json['v'] != schemaVersion) return null; // no migrations yet
      final mode = GameMode.fromStorageKey(json['mode'] as String);
      final w = json['w'] as int;
      final h = json['h'] as int;
      final cells = json['cells'] as List;
      if (mode == null || w <= 0 || h <= 0 || cells.length != w * h) {
        return null;
      }
      final changes = <GridPoint, JewelColor?>{};
      for (var i = 0; i < cells.length; i++) {
        final name = cells[i];
        if (name == null) continue;
        changes[GridPoint(i % w, i ~/ w)] = JewelColor.values.byName(
          name as String,
        );
      }
      final board = Board.empty(width: w, height: h).withCells(changes);

      final trayJson = json['tray'] as List;
      final tray = <Piece?>[
        for (final p in trayJson)
          p == null
              ? null
              : Piece(
                  id: (p as Map)['id'] as int,
                  shape: PieceCatalogue.byId(p['shape'] as String)!,
                  color: JewelColor.values.byName(p['color'] as String),
                ),
      ];

      final score = json['score'] as int;
      final lines = json['lines'] as int;
      final streak = json['comboStreak'] as int;
      final misses = json['comboMisses'] as int;
      final nextId = json['nextId'] as int;
      if (score < 0 || lines < 0 || streak < 0 || misses < 0) return null;
      // Optional: saves from before power-ups existed have none used.
      final used = <PowerUp>{};
      for (final id in (json['powerUps'] as List?) ?? const []) {
        final p = PowerUp.fromId(id as String);
        if (p == null) return null;
        used.add(p);
      }

      return GameSnapshot(
        mode: mode,
        board: board,
        tray: tray,
        score: score,
        linesCleared: lines,
        combo: ComboState(streak: streak, misses: misses),
        nextPieceId: nextId,
        usedPowerUps: used,
      );
    } catch (_) {
      // Wrong types, unknown shape/colour names, etc.
      return null;
    }
  }
}
