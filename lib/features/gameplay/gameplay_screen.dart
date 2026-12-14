import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/game_colors.dart';
import '../../game/controllers/drag_controller.dart';
import '../../game/controllers/game_controller.dart';
import '../../game/models/board.dart';
import '../../game/models/grid_point.dart';
import '../../game/models/jewel_color.dart';
import '../../game/rendering/board_painter.dart';
import '../../game/widgets/drag_layer.dart';
import '../../game/widgets/game_board.dart';
import '../../game/widgets/piece_tray.dart';
import '../debug/shape_gallery_screen.dart';

/// Gameplay: responsive 8×8 board and a three-piece tray with drag & drop.
///
/// Phase 2 scope: placement only. Line clears/score (Phase 3) and the fair
/// generator plus game over (Phase 4) are not implemented yet.
class GameplayScreen extends StatefulWidget {
  const GameplayScreen({
    super.key,
    this.controller,
    this.random,
    this.lift = PieceLift.medium,
    this.showDropPreview = true,
  });

  /// Injectable for tests; otherwise the screen creates and owns one.
  final GameController? controller;
  final Random? random;
  final PieceLift lift;
  final bool showDropPreview;

  @override
  State<GameplayScreen> createState() => _GameplayScreenState();
}

class _GameplayScreenState extends State<GameplayScreen> {
  late final GameController _game =
      widget.controller ?? GameController(random: widget.random);
  late final DragController _drag = DragController(
    game: _game,
    gridRect: _boardGridRect,
    lift: widget.lift,
  );
  final _boardPaintKey = GlobalKey();
  final _trayPieceKeys = List.generate(
    GameController.trayCapacity,
    (_) => GlobalKey(),
  );

  @override
  void didUpdateWidget(GameplayScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    _drag.lift = widget.lift;
  }

  @override
  void dispose() {
    _drag.dispose();
    if (widget.controller == null) _game.dispose();
    super.dispose();
  }

  Rect? _globalRectOf(GlobalKey key) {
    final box = key.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize || !box.attached) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  Rect? _boardGridRect() {
    final rect = _globalRectOf(_boardPaintKey);
    return rect == null
        ? null
        : BoardPainter.gridRect(rect.size).shift(rect.topLeft);
  }

  void _onSlotPointer(int slot, PointerEvent e) {
    switch (e) {
      case PointerDownEvent():
        _drag.start(slot: slot, pointer: e.pointer, position: e.position);
      case PointerMoveEvent():
        _drag.move(pointer: e.pointer, position: e.position);
      case PointerUpEvent():
        _drag.end(pointer: e.pointer, position: e.position);
      case PointerCancelEvent():
        _drag.cancel(pointer: e.pointer);
    }
  }

  // Debug helper: scatter blocks so placement can be tried on a busy board.
  void _toggleDemoFill() {
    if (_drag.isBusy) return;
    final board = _game.board;
    if (!board.isEmpty) {
      _game.debugSetBoard(Board.empty());
      return;
    }
    final random = _game.debugRandom;
    final changes = <GridPoint, JewelColor?>{};
    for (var y = 0; y < board.height; y++) {
      for (var x = 0; x < board.width; x++) {
        if (random.nextDouble() < 0.4) {
          changes[GridPoint(x, y)] =
              JewelColor.values[random.nextInt(JewelColor.values.length)];
        }
      }
    }
    _game.debugSetBoard(board.withCells(changes));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecoratedBox(
        decoration: AppTheme.backgroundDecoration,
        child: DragLayer(
          drag: _drag,
          trayPieceRect: (slot) => _globalRectOf(_trayPieceKeys[slot]),
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                // Proportional layout: header, board (focus), tray.
                final width = constraints.maxWidth;
                final height = constraints.maxHeight;
                final trayHeight = (height * 0.22).clamp(96.0, 200.0);
                final boardSide = min(width - 24, height - trayHeight - 96);
                final boardCell = boardSide / Board.standardSize;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Column(
                    children: [
                      const _Header(),
                      Expanded(
                        child: Center(
                          child: SizedBox.square(
                            dimension: boardSide,
                            child: ListenableBuilder(
                              listenable: _game,
                              builder: (context, _) => GameBoard(
                                board: _game.board,
                                paintKey: _boardPaintKey,
                                preview: widget.showDropPreview
                                    ? _drag.preview
                                    : null,
                              ),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(
                        height: trayHeight,
                        child: ListenableBuilder(
                          listenable: Listenable.merge([
                            _game,
                            _drag.activeSlot,
                          ]),
                          builder: (context, _) => PieceTray(
                            pieces: _game.tray,
                            maxCellSize: boardCell * 0.6,
                            hiddenSlot: _drag.activeSlot.value,
                            pieceKeys: _trayPieceKeys,
                            onSlotPointer: _onSlotPointer,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endTop,
      floatingActionButton: kDebugMode
          ? _DebugMenu(
              onNewTray: () {
                if (!_drag.isBusy) _game.debugDealNewTray();
              },
              onToggleFill: _toggleDemoFill,
            )
          : null,
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Text(
        'Jewel Lines',
        style: Theme.of(context).textTheme.headlineMedium?.copyWith(
          fontWeight: FontWeight.w900,
          color: GameColors.outlineNavy,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

/// Development-only tools; not shown in release builds.
class _DebugMenu extends StatelessWidget {
  const _DebugMenu({required this.onNewTray, required this.onToggleFill});

  final VoidCallback onNewTray;
  final VoidCallback onToggleFill;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: 'Debug tools',
      icon: const Icon(Icons.bug_report_rounded, color: GameColors.outlineNavy),
      onSelected: (value) {
        switch (value) {
          case 'tray':
            onNewTray();
          case 'fill':
            onToggleFill();
          case 'gallery':
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const ShapeGalleryScreen(),
              ),
            );
        }
      },
      itemBuilder: (_) => const [
        PopupMenuItem(value: 'tray', child: Text('New random tray')),
        PopupMenuItem(value: 'fill', child: Text('Toggle demo board fill')),
        PopupMenuItem(value: 'gallery', child: Text('Shape gallery')),
      ],
    );
  }
}
