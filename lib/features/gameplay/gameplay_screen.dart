import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/game_colors.dart';
import '../../data/repositories/game_repository.dart';
import '../../game/controllers/drag_controller.dart';
import '../../game/controllers/game_controller.dart';
import '../../game/models/board.dart';
import '../../game/models/game_mode.dart';
import '../../game/models/grid_point.dart';
import '../../game/models/jewel_color.dart';
import '../../game/rendering/board_painter.dart';
import '../../game/logic/drop_targeting.dart';
import '../../game/widgets/clear_effects_layer.dart';
import '../../game/widgets/drag_layer.dart';
import '../../game/widgets/game_board.dart';
import '../../game/widgets/piece_tray.dart';
import '../../game/widgets/score_header.dart';
import '../debug/shape_gallery_screen.dart';
import '../../app/widgets/joy_button.dart';
import '../game_over/game_over_overlay.dart';
import '../pause/pause_overlay.dart';
import 'game_autosave.dart';
import '../../app/theme/typography.dart';

/// Gameplay: responsive 8×8 board and a three-piece tray with drag & drop.
///
/// Owns the running game for its lifetime: Pause and Game Over are overlays
/// on top of the live board, so the game state is never rebuilt. Android
/// Back opens Pause; losing focus auto-pauses.
class GameplayScreen extends StatefulWidget {
  const GameplayScreen({
    super.key,
    this.controller,
    this.random,
    this.lift = PieceLift.medium,
    this.showDropPreview = true,
    this.reduceEffects = false,
    this.repository,
    this.startNew = false,
  });

  /// Injectable (e.g. restored from a save); otherwise the screen creates and
  /// owns one.
  final GameController? controller;

  /// When set, the game is saved after every change and when the app is
  /// backgrounded.
  final GameRepository? repository;

  /// Ignore any saved game and start fresh (the save is overwritten).
  final bool startNew;
  final Random? random;
  final PieceLift lift;
  final bool showDropPreview;

  /// Calmer feedback: no flash, shake-like motion or particles.
  final bool reduceEffects;

  @override
  State<GameplayScreen> createState() => _GameplayScreenState();
}

class _GameplayScreenState extends State<GameplayScreen>
    with WidgetsBindingObserver {
  late final GameController _game = widget.controller ?? _createGame();
  late final bool _ownsGame = widget.controller == null;

  /// Restores the saved Classic game if there is one, else starts fresh.
  GameController _createGame() {
    final repository = widget.repository;
    if (repository == null) return GameController(random: widget.random);
    final best = repository.bestScore(GameMode.classic);
    final saved = widget.startNew
        ? null
        : repository.loadActiveGame(GameMode.classic);
    return saved == null
        ? GameController(random: widget.random, bestScore: best)
        : GameController.restore(saved, bestScore: best);
  }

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

  GameAutosave? _autosave;
  bool _paused = false;
  bool _leaving = false;

  /// Sound and haptics (absent in isolated widget tests).
  AppServices? _services;
  StreamSubscription<Object>? _placementFeedback;
  bool _wasGameOver = false;
  Timer? _gameOverSound;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final repository = widget.repository;
    if (repository != null) {
      _autosave = GameAutosave(game: _game, repository: repository);
      // Persist the starting state too (e.g. "New Game" replaces the
      // previous save immediately).
      _autosave!.save();
    }
    _placementFeedback = _game.placements.listen((outcome) {
      _services?.audio.placed(outcome);
      _services?.haptics.placed(outcome);
    });
    // Read eagerly: a lazy initialiser would first run after the change.
    _wasGameOver = _game.isGameOver;
    _game.addListener(_onGameChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _services = AppScope.maybeOf(context);
  }

  void _onGameChanged() {
    final over = _game.isGameOver;
    if (over && !_wasGameOver) {
      // Let the final placement/clear sounds play first; the jingle lands
      // as the Game Over card appears.
      _gameOverSound = Timer(const Duration(milliseconds: 700), () {
        if (mounted && _game.isGameOver) _services?.audio.gameOver();
      });
    }
    _wasGameOver = over;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) return;
    // The app may be about to stop (backgrounded, task switcher, screen off,
    // system dialog): pause and save so a relaunch restores the exact game.
    _pause();
    _autosave?.save();
  }

  bool get _canGoHome => Navigator.of(context).canPop();

  void _pause() {
    if (_paused || _game.isGameOver || !mounted) return;
    _drag.abort();
    _services?.audio.setDucked(true);
    setState(() => _paused = true);
  }

  void _resume() {
    if (!_paused) return;
    _services?.audio.setDucked(false);
    setState(() => _paused = false);
  }

  void _restart() {
    _game.newGame();
    _services?.audio.setDucked(false);
    setState(() => _paused = false);
  }

  Future<void> _goHome() async {
    if (_leaving) return;
    _leaving = true;
    await _autosave?.save();
    if (mounted) Navigator.of(context).pop();
  }

  /// Android Back: open Pause; from Pause, resume; after Game Over, Home.
  void _onBack() {
    if (_game.isGameOver) {
      if (_canGoHome) _goHome();
    } else if (_paused) {
      _resume();
    } else {
      _pause();
    }
  }

  @override
  void didUpdateWidget(GameplayScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    _drag.lift = widget.lift;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _placementFeedback?.cancel();
    _gameOverSound?.cancel();
    _game.removeListener(_onGameChanged);
    _services?.audio.setDucked(false);
    _autosave?.dispose();
    _drag.dispose();
    if (_ownsGame) _game.dispose();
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
        if (_drag.start(slot: slot, pointer: e.pointer, position: e.position)) {
          _services?.audio.pickUp();
          _services?.haptics.pickUp();
        }
      case PointerMoveEvent():
        _drag.move(pointer: e.pointer, position: e.position);
      case PointerUpEvent():
        final overBoard = _drag.preview.value != null;
        final placed = _drag.end(pointer: e.pointer, position: e.position);
        if (!placed && overBoard) _services?.audio.invalid();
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
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack();
      },
      child: _buildScaffold(),
    );
  }

  Widget _buildScaffold() {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          _buildPlayArea(),
          if (_paused)
            ListenableBuilder(
              listenable: _game,
              builder: (context, _) => PauseOverlay(
                score: _game.score,
                bestScore: _game.bestScore,
                onResume: _resume,
                onRestart: _restart,
                onHome: _canGoHome ? _goHome : null,
              ),
            ),
          ListenableBuilder(
            listenable: _game,
            builder: (context, _) => _game.isGameOver
                ? GameOverOverlay(
                    score: _game.score,
                    bestScore: _game.bestScore,
                    isNewBest: _game.isNewBest,
                    linesCleared: _game.linesCleared,
                    reduceEffects: widget.reduceEffects,
                    onPlayAgain: _game.newGame,
                    onHome: _canGoHome ? _goHome : null,
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  Widget _buildPlayArea() {
    return DecoratedBox(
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
              final boardSide = max(
                0.0,
                min(width - 24, height - trayHeight - 96),
              );
              final boardCell = boardSide / Board.standardSize;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Column(
                  children: [
                    ListenableBuilder(
                      listenable: _game,
                      builder: (context, _) => ScoreHeader(
                        score: _game.score,
                        bestScore: _game.bestScore,
                        comboMultiplier: _game.combo.isActive
                            ? _game.combo.multiplier
                            : 0,
                        animate: !widget.reduceEffects,
                        leading: RoundIconButton(
                          key: const ValueKey('pause-button'),
                          icon: Icons.pause_rounded,
                          tooltip: 'Pause',
                          onPressed: _pause,
                        ),
                        trailing: kDebugMode
                            ? _DebugMenu(
                                onNewTray: () {
                                  if (!_drag.isBusy) {
                                    _game.debugDealNewTray();
                                  }
                                },
                                onToggleFill: _toggleDemoFill,
                              )
                            : null,
                      ),
                    ),
                    Expanded(
                      child: Center(
                        child: SizedBox.square(
                          dimension: boardSide,
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Positioned.fill(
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
                              Positioned.fill(
                                child: IgnorePointer(
                                  child: ClearEffectsLayer(
                                    placements: _game.placements,
                                    boardWidth: _game.board.width,
                                    boardHeight: _game.board.height,
                                    reduceEffects: widget.reduceEffects,
                                  ),
                                ),
                              ),
                              Positioned(
                                top: -14,
                                left: 0,
                                right: 0,
                                child: IgnorePointer(
                                  child: _LineReadyCue(preview: _drag.preview),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    SizedBox(
                      height: trayHeight,
                      child: ListenableBuilder(
                        listenable: Listenable.merge([_game, _drag.activeSlot]),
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
    );
  }
}

/// Small "LINE READY!" badge on the board's top edge while the current
/// drop would complete at least one line.
class _LineReadyCue extends StatelessWidget {
  const _LineReadyCue({required this.preview});

  final ValueListenable<DropPreview?> preview;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<DropPreview?>(
      valueListenable: preview,
      builder: (context, value, _) {
        final ready = value != null && value.lineCells.isNotEmpty;
        return AnimatedOpacity(
          opacity: ready ? 1 : 0,
          duration: const Duration(milliseconds: 120),
          child: Center(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: GameColors.topaz,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: GameColors.outlineNavy, width: 2),
              ),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 3),
                child: Text(
                  'LINE READY!',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    fontFamily: AppFonts.display,
                    letterSpacing: 1,
                    color: GameColors.outlineNavy,
                  ),
                ),
              ),
            ),
          ),
        );
      },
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
