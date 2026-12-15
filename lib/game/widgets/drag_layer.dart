import 'package:material_ui/material_ui.dart';

import '../controllers/drag_controller.dart';
import 'piece_view.dart';
import '../rendering/block_theme.dart';

/// Wraps the play area and draws the lifted piece above everything.
///
/// Invalid drops animate back to the piece's tray slot, then release the
/// input lock via [DragController.completeReturn].
class DragLayer extends StatefulWidget {
  const DragLayer({
    super.key,
    required this.drag,
    required this.trayPieceRect,
    required this.child,
    this.palette,
    this.returnDuration = const Duration(milliseconds: 180),
  });

  final DragController drag;

  /// Global rect of the piece resting in tray [slot], if laid out.
  final Rect? Function(int slot) trayPieceRect;

  final Widget child;

  /// Block theme; defaults to the app's active theme ([BlockThemeScope]).
  final BlockTheme? palette;
  final Duration returnDuration;

  @override
  State<DragLayer> createState() => _DragLayerState();
}

class _DragLayerState extends State<DragLayer>
    with SingleTickerProviderStateMixin {
  final _stackKey = GlobalKey();
  late final AnimationController _returnAnim = AnimationController(
    vsync: this,
    duration: widget.returnDuration,
  )..addStatusListener(_onReturnStatus);

  Rect? _returnStart;
  Rect? _returnEnd;

  @override
  void initState() {
    super.initState();
    widget.drag.addListener(_onDragChanged);
  }

  @override
  void didUpdateWidget(DragLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.drag != widget.drag) {
      oldWidget.drag.removeListener(_onDragChanged);
      widget.drag.addListener(_onDragChanged);
    }
  }

  @override
  void dispose() {
    widget.drag.removeListener(_onDragChanged);
    _returnAnim.dispose();
    super.dispose();
  }

  void _onDragChanged() {
    final drag = widget.drag;
    if (drag.phase == DragPhase.returning && !_returnAnim.isAnimating) {
      final from = drag.returnFrom;
      final slot = drag.activeSlot.value;
      final to = slot == null ? null : widget.trayPieceRect(slot);
      if (from == null ||
          to == null ||
          widget.returnDuration == Duration.zero) {
        // Nothing to animate (e.g. dropped before the board was laid out).
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => drag.completeReturn(),
        );
      } else {
        _returnStart = from;
        _returnEnd = to;
        _returnAnim.forward(from: 0);
      }
    }
    setState(() {});
  }

  void _onReturnStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      _returnStart = null;
      _returnEnd = null;
      widget.drag.completeReturn();
    }
  }

  Rect? _currentRect() {
    final drag = widget.drag;
    if (drag.phase == DragPhase.dragging) return drag.pieceRect;
    if (drag.phase == DragPhase.returning &&
        _returnStart != null &&
        _returnEnd != null) {
      return Rect.lerp(
        _returnStart,
        _returnEnd,
        Curves.easeOutCubic.transform(_returnAnim.value),
      );
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      key: _stackKey,
      children: [
        widget.child,
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _returnAnim,
              builder: (context, _) {
                final piece = widget.drag.piece;
                final globalRect = _currentRect();
                final box =
                    _stackKey.currentContext?.findRenderObject() as RenderBox?;
                if (piece == null || globalRect == null || box == null) {
                  return const SizedBox.shrink();
                }
                final topLeft = box.globalToLocal(globalRect.topLeft);
                return Stack(
                  children: [
                    Positioned(
                      left: topLeft.dx,
                      top: topLeft.dy,
                      child: PieceView(
                        piece: piece,
                        cellSize: globalRect.width / piece.shape.width,
                        palette: widget.palette,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
