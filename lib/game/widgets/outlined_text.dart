import 'package:material_ui/material_ui.dart';

import '../../app/theme/game_colors.dart';
import '../../app/theme/typography.dart';

/// Chunky, friendly text with a navy outline, readable over any background.
class OutlinedText extends StatelessWidget {
  const OutlinedText(
    this.text, {
    super.key,
    required this.fontSize,
    this.color = Colors.white,
    this.outlineColor = GameColors.outlineNavy,
  });

  final String text;
  final double fontSize;
  final Color color;
  final Color outlineColor;

  @override
  Widget build(BuildContext context) {
    final base = TextStyle(
      fontSize: fontSize,
      fontWeight: FontWeight.w900,
      fontFamily: AppFonts.display,
      height: 1.05,
      letterSpacing: 0.5,
    );
    return Stack(
      children: [
        // Outline copy is decorative; screen readers read the text once.
        ExcludeSemantics(
          child: Text(
            text,
            style: base.copyWith(
              foreground: Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = fontSize * 0.16
                ..strokeJoin = StrokeJoin.round
                ..color = outlineColor,
            ),
          ),
        ),
        Text(text, style: base.copyWith(color: color)),
      ],
    );
  }
}
