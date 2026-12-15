import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../data/models/game_snapshot.dart';
import '../logic/game_over_checker.dart';
import '../logic/placement_validator.dart';
import '../logic/piece_generator.dart';
import '../logic/scoring_service.dart';
import '../logic/turn_resolver.dart';
import '../models/board.dart';
import '../models/game_mode.dart';
import '../models/grid_point.dart';
import '../models/piece.dart';
import '../models/power_up.dart';

/// Source of truth for the running game. Widgets render this state and
/// forward user actions; they never change the board directly.
///
/// Turn order after a valid placement: place → clear lines → score/combo →
/// mark piece used → refill when all three are used → game-over check.
class GameController extends ChangeNotifier {
  GameController({
    PieceGenerator? generator,
    Random? random,
    Board? board,
    List<Piece?>? tray,
    int bestScore = 0,
    this.mode = GameMode.classic,
  }) : _generator = generator ?? PieceGenerator(random: random),
       _board = board ?? Board.empty(),
       _bestScore = bestScore,
       _bestAtStart = bestScore {
    if (tray != null) {
      _checkTray(tray);
      _tray = List.of(tray);
      _nextPieceId = tray.whereType<Piece>().fold(
        0,
        (m, p) => max(m, p.id + 1),
      );
      if (_tray.every((p) => p == null)) _tray = _dealTray();
    } else {
      _tray = _dealTray();
    }
    _updateGameOver();
  }

  /// Restores a saved game exactly as it was.
  factory GameController.restore(
    GameSnapshot snapshot, {
    PieceGenerator? generator,
    int bestScore = 0,
  }) {
    final c = GameController(
      generator: generator,
      board: snapshot.board,
      tray: snapshot.tray,
      bestScore: max(bestScore, snapshot.score),
      mode: snapshot.mode,
    );
    c._score = snapshot.score;
    c._linesCleared = snapshot.linesCleared;
    c._combo = snapshot.combo;
    c._nextPieceId = max(c._nextPieceId, snapshot.nextPieceId);
    c._usedPowerUps.addAll(snapshot.usedPowerUps);
    // A restored game keeps "new best" relative to the stored best.
    c._bestAtStart = bestScore;
    return c;
  }

  static const int trayCapacity = 3;

  /// The Bomb clears a square of this many cells per side.
  static const int bombSize = 3;

  final GameMode mode;
  final PieceGenerator _generator;
  Board _board;
  late List<Piece?> _tray;
  int _nextPieceId = 0;
  int _score = 0;
  int _bestScore;
  int _bestAtStart;
  int _linesCleared = 0;
  ComboState _combo = ComboState.none;
  bool _isGameOver = false;
  final Set<PowerUp> _usedPowerUps = {};
  final _placements = StreamController<PlacementOutcome>.broadcast(sync: true);

  Board get board => _board;
  int get score => _score;

  /// Best score for this mode, including the current game.
  int get bestScore => _bestScore;

  /// Whether this game has beaten the best score it started with.
  bool get isNewBest => _score > _bestAtStart;
  int get linesCleared => _linesCleared;
  ComboState get combo => _combo;

  /// True when no remaining tray piece fits anywhere on the board.
  bool get isGameOver => _isGameOver;

  /// Whether [powerUp] was already used in this game (once per game).
  bool hasUsed(PowerUp powerUp) => _usedPowerUps.contains(powerUp);

  /// One event per successful placement, for line-clear/score feedback.
  /// Emitted after state is updated.
  Stream<PlacementOutcome> get placements => _placements.stream;

  /// Three slots; `null` marks a piece that has already been used.
  List<Piece?> get tray => List.unmodifiable(_tray);

  /// Places the piece in tray [slot] at board [origin].
  ///
  /// Revalidates the move (the drag preview is never trusted) and requires
  /// [pieceId] to match the slot's current piece, so a stale or repeated
  /// drop can never place the same piece twice. Returns whether it placed.
  bool tryPlace({
    required int slot,
    required int pieceId,
    required GridPoint origin,
  }) {
    if (_isGameOver) return false;
    if (slot < 0 || slot >= trayCapacity) return false;
    final piece = _tray[slot];
    if (piece == null || piece.id != pieceId) return false;
    if (!PlacementValidator.canPlace(_board, piece.shape, origin)) {
      return false;
    }

    final result = TurnResolver.resolve(
      board: _board,
      piece: piece,
      origin: origin,
      combo: _combo,
    );
    final outcome = result.outcome;
    _board = result.board;
    _score += outcome.score.total;
    if (_score > _bestScore) _bestScore = _score;
    _linesCleared += outcome.lines.count;
    _combo = outcome.score.comboAfter;
    _tray[slot] = null;
    if (_tray.every((p) => p == null)) _tray = _dealTray();
    _updateGameOver();
    notifyListeners();
    _placements.add(outcome);
    return true;
  }

  /// Cells the Bomb clears when aimed at [cell]: a 3×3 square centred on
  /// it, moved inwards at the edges so it always lies fully on the board.
  List<GridPoint> bombArea(GridPoint cell) {
    final left = (cell.x - 1).clamp(0, _board.width - bombSize);
    final top = (cell.y - 1).clamp(0, _board.height - bombSize);
    return [
      for (var y = top; y < top + bombSize; y++)
        for (var x = left; x < left + bombSize; x++) GridPoint(x, y),
    ];
  }

  /// Whether a Bomb at [cell] is allowed: not used yet this game and at
  /// least one block would be cleared (so it is never wasted).
  bool canUseBomb(GridPoint cell) =>
      !hasUsed(PowerUp.bomb) &&
      _board.inBounds(cell.x, cell.y) &&
      bombArea(cell).any((p) => _board.isOccupied(p.x, p.y));

  /// Clears the [bombArea] around [cell]. Works after game over too (it can
  /// rescue a stuck game). No points are scored. Returns whether it ran.
  bool useBomb(GridPoint cell) {
    if (!canUseBomb(cell)) return false;
    _board = _board.withCells({for (final p in bombArea(cell)) p: null});
    _usedPowerUps.add(PowerUp.bomb);
    _updateGameOver();
    notifyListeners();
    return true;
  }

  /// Whether Shuffle can still be used in this game.
  bool get canUseShuffle => !hasUsed(PowerUp.shuffle);

  /// Replaces the tray with three new pieces. Works after game over too.
  /// Returns whether it ran.
  bool useShuffle() {
    if (!canUseShuffle) return false;
    _tray = _dealTray();
    _usedPowerUps.add(PowerUp.shuffle);
    _updateGameOver();
    notifyListeners();
    return true;
  }

  /// Starts a fresh game in the same mode, keeping the best score.
  void newGame() {
    _board = Board.empty(width: _board.width, height: _board.height);
    _usedPowerUps.clear();
    _score = 0;
    _linesCleared = 0;
    _combo = ComboState.none;
    _bestAtStart = _bestScore;
    _tray = _dealTray();
    _updateGameOver();
    notifyListeners();
  }

  /// Serialisable copy of the current game (for saving).
  GameSnapshot snapshot() => GameSnapshot(
    mode: mode,
    board: _board,
    tray: List.of(_tray),
    score: _score,
    linesCleared: _linesCleared,
    combo: _combo,
    nextPieceId: _nextPieceId,
    usedPowerUps: Set.of(_usedPowerUps),
  );

  List<Piece?> _dealTray() {
    final pieces = _generator.nextSet(
      board: _board,
      score: _score,
      firstId: _nextPieceId,
      count: trayCapacity,
    );
    _nextPieceId += pieces.length;
    // Must be a nullable list: used slots are set to null.
    return List<Piece?>.of(pieces);
  }

  void _updateGameOver() {
    _isGameOver = GameOverChecker.isGameOver(_board, _tray);
  }

  static void _checkTray(List<Piece?> tray) {
    if (tray.length != trayCapacity) {
      throw ArgumentError('Tray must have $trayCapacity slots.');
    }
  }

  @override
  void dispose() {
    _placements.close();
    super.dispose();
  }

  // ---- Development helpers (used by the debug menu only) ----

  void debugDealNewTray() {
    _tray = _dealTray();
    _updateGameOver();
    notifyListeners();
  }

  void debugSetBoard(Board board) {
    _board = board;
    _updateGameOver();
    notifyListeners();
  }

  Random get debugRandom => _generator.random;
}
