import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../logic/drop_targeting.dart';
import '../models/piece.dart';
import 'game_controller.dart';

/// How far above the finger a dragged piece floats (logical pixels).
/// Exposed as a player setting in Phase 6.
enum PieceLift {
  low(32),
  medium(64),
  high(96);

  const PieceLift(this.offset);
  final double offset;
}

enum DragPhase {
  /// No drag; a new piece may be picked up.
  idle,

  /// A piece follows the pointer.
  dragging,

  /// An invalid drop is animating back to the tray. Input is locked so
  /// board coordinates are never ambiguous.
  returning,
}

/// Tracks a single drag from the tray to the board. Only one pointer can
/// drag at a time; other pointers are ignored until the drag fully ends.
///
/// All geometry is in global (screen) logical coordinates.
class DragController extends ChangeNotifier {
  DragController({
    required this.game,
    required this.gridRect,
    this.lift = PieceLift.medium,
  });

  final GameController game;

  /// The board's grid area in global coordinates, or `null` if the board is
  /// not laid out yet.
  final Rect? Function() gridRect;

  PieceLift lift;

  /// Current snapped preview; only notifies when the target cell or validity
  /// changes, so the ghost layer doesn't repaint on every pointer move.
  final ValueNotifier<DropPreview?> preview = ValueNotifier(null);

  /// Tray slot whose piece is currently lifted (hidden in the tray).
  final ValueNotifier<int?> activeSlot = ValueNotifier(null);

  DragPhase _phase = DragPhase.idle;
  Piece? _piece;
  int? _pointer;
  Offset _position = Offset.zero;
  Rect? _returnFrom;

  DragPhase get phase => _phase;
  bool get isBusy => _phase != DragPhase.idle;
  Piece? get piece => _piece;

  /// Where an invalid drop started its return animation.
  Rect? get returnFrom => _returnFrom;

  /// Board cell size; the lifted piece is drawn at full board scale so it
  /// matches the ghost exactly.
  double get cellSize {
    final grid = gridRect();
    return grid == null ? 0 : grid.width / game.board.width;
  }

  /// Rect of the floating piece: centred horizontally on the pointer, its
  /// bottom edge [lift] above the pointer so the finger never hides it.
  Rect? get pieceRect {
    final piece = _piece;
    if (piece == null || _phase != DragPhase.dragging) return null;
    final cell = cellSize;
    final w = piece.shape.width * cell;
    final h = piece.shape.height * cell;
    return Rect.fromLTWH(
      _position.dx - w / 2,
      _position.dy - lift.offset - h,
      w,
      h,
    );
  }

  /// Picks up the piece in [slot]. Returns false if busy or the slot is empty.
  bool start({
    required int slot,
    required int pointer,
    required Offset position,
  }) {
    if (_phase != DragPhase.idle || game.isGameOver) return false;
    if (slot < 0 || slot >= game.tray.length) return false;
    final piece = game.tray[slot];
    if (piece == null) return false;

    _phase = DragPhase.dragging;
    _piece = piece;
    _pointer = pointer;
    _position = position;
    activeSlot.value = slot;
    _updatePreview();
    notifyListeners();
    return true;
  }

  void move({required int pointer, required Offset position}) {
    if (_phase != DragPhase.dragging || pointer != _pointer) return;
    _position = position;
    _updatePreview();
    notifyListeners();
  }

  /// Drops the piece. Commits through [GameController.tryPlace] (which
  /// revalidates) or starts the return-to-tray animation. Returns whether the
  /// piece was placed.
  bool end({required int pointer, required Offset position}) {
    if (_phase != DragPhase.dragging || pointer != _pointer) return false;
    _position = position;
    _updatePreview();
    final target = preview.value;
    final placed =
        target != null &&
        target.isValid &&
        game.tryPlace(
          slot: activeSlot.value!,
          pieceId: _piece!.id,
          origin: target.origin,
        );
    if (placed) {
      _reset();
    } else {
      _beginReturn();
    }
    notifyListeners();
    return placed;
  }

  /// The system cancelled the pointer (e.g. app lost focus): return the piece.
  void cancel({required int pointer}) {
    if (_phase != DragPhase.dragging || pointer != _pointer) return;
    _beginReturn();
    notifyListeners();
  }

  /// Cancels any active drag regardless of pointer (e.g. the game was
  /// paused mid-drag). The piece returns to the tray; nothing is placed.
  void abort() {
    if (_phase != DragPhase.dragging) return;
    _beginReturn();
    notifyListeners();
  }

  /// Called by the view when the return animation finishes.
  void completeReturn() {
    if (_phase != DragPhase.returning) return;
    _reset();
    notifyListeners();
  }

  void _updatePreview() {
    final grid = gridRect();
    final rect = pieceRect;
    preview.value = (grid == null || rect == null)
        ? null
        : DropTargeting.preview(
            board: game.board,
            piece: _piece!,
            pieceTopLeft: rect.topLeft,
            gridRect: grid,
          );
  }

  void _beginReturn() {
    _returnFrom = pieceRect;
    _phase = DragPhase.returning;
    _pointer = null;
    preview.value = null;
  }

  void _reset() {
    _phase = DragPhase.idle;
    _piece = null;
    _pointer = null;
    _returnFrom = null;
    preview.value = null;
    activeSlot.value = null;
  }

  @override
  void dispose() {
    preview.dispose();
    activeSlot.dispose();
    super.dispose();
  }
}
