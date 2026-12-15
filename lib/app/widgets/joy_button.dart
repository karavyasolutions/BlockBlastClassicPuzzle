import 'package:material_ui/material_ui.dart';

import '../app_services.dart';
import '../theme/game_colors.dart';
import '../theme/typography.dart';

/// Chunky, friendly button used across all screens: rounded, navy outline,
/// a darker "lip" underneath, and a gentle press-down animation.
class JoyButton extends StatefulWidget {
  const JoyButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.color = GameColors.emerald,
    this.icon,
    this.badge,
    this.height = 64,
    this.fontSize = 22,
    this.iconAbove = false,
  });

  final String label;

  /// `null` renders a disabled (greyed, non-tappable) button.
  final VoidCallback? onPressed;
  final Color color;
  final IconData? icon;

  /// Small text chip (e.g. "Coming soon") shown at the trailing edge.
  final String? badge;
  final double height;
  final double fontSize;

  /// Stacks the icon above the label (for narrow side-by-side buttons).
  final bool iconAbove;

  @override
  State<JoyButton> createState() => _JoyButtonState();
}

class _JoyButtonState extends State<JoyButton> {
  static const double _lip = 5;
  bool _down = false;

  bool get _enabled => widget.onPressed != null;

  void _setDown(bool value) {
    if (_enabled && _down != value) setState(() => _down = value);
  }

  @override
  Widget build(BuildContext context) {
    final base = _enabled ? widget.color : const Color(0xFFB9BFD3);
    final lip = Color.lerp(base, Colors.black, 0.28)!;
    final offset = _down ? _lip - 1 : 0.0;

    return Semantics(
      button: true,
      enabled: _enabled,
      label: widget.badge == null
          ? widget.label
          : '${widget.label}, ${widget.badge}',
      excludeSemantics: true,
      child: GestureDetector(
        onTapDown: (_) => _setDown(true),
        onTapUp: (_) => _setDown(false),
        onTapCancel: () => _setDown(false),
        onTap: widget.onPressed == null
            ? null
            : () {
                AppScope.maybeOf(context)?.audio.tap();
                widget.onPressed!();
              },
        child: SizedBox(
          height: widget.height,
          child: Stack(
            children: [
              // Lip.
              Positioned.fill(
                top: _lip,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: lip,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: GameColors.outlineNavy,
                      width: 2.5,
                    ),
                  ),
                ),
              ),
              // Face.
              AnimatedPositioned(
                duration: const Duration(milliseconds: 70),
                left: 0,
                right: 0,
                top: offset,
                bottom: _lip - offset,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color.lerp(base, Colors.white, 0.18)!, base],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: GameColors.outlineNavy,
                      width: 2.5,
                    ),
                  ),
                  child: _content(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _content() {
    final textColor = _enabled ? Colors.white : const Color(0xFF6D7591);
    if (widget.iconAbove) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.icon != null)
                Icon(
                  widget.icon,
                  color: textColor,
                  size: widget.fontSize * 1.6,
                ),
              _label(textColor),
            ],
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (widget.icon != null) ...[
            Icon(widget.icon, color: textColor, size: widget.fontSize * 1.2),
            const SizedBox(width: 8),
          ],
          // Shrinks to fit rather than truncating (small screens, large
          // system text).
          Flexible(
            child: FittedBox(fit: BoxFit.scaleDown, child: _label(textColor)),
          ),
          if (widget.badge != null) ...[
            const SizedBox(width: 8),
            DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                child: Text(
                  widget.badge!,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: GameColors.outlineNavy,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _label(Color textColor) => Text(
    widget.label,
    maxLines: 1,
    style: TextStyle(
      color: textColor,
      fontSize: widget.fontSize,
      fontWeight: FontWeight.w900,
      fontFamily: AppFonts.display,
      letterSpacing: 1,
      shadows: _enabled
          ? const [Shadow(color: Color(0x55000000), offset: Offset(0, 2))]
          : null,
    ),
  );
}

/// Round icon button (≥48 dp) for secondary actions such as Pause or Help.
class RoundIconButton extends StatelessWidget {
  const RoundIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.size = 48,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white,
        shape: const CircleBorder(
          side: BorderSide(color: GameColors.outlineNavy, width: 2.5),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox.square(
            dimension: size,
            child: Icon(icon, color: GameColors.outlineNavy, size: size * 0.55),
          ),
        ),
      ),
    );
  }
}
