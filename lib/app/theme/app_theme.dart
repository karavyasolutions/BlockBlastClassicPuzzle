import 'package:material_ui/material_ui.dart';

import 'game_colors.dart';
import 'typography.dart';

/// Bright, friendly light theme. A dark theme is intentionally not provided
/// as the default visual direction.
abstract final class AppTheme {
  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: GameColors.sapphire,
      brightness: Brightness.light,
    );
    final base = Typography.blackMountainView.apply(
      fontFamily: AppFonts.body,
      bodyColor: GameColors.outlineNavy,
      displayColor: GameColors.outlineNavy,
    );
    TextStyle? display(TextStyle? s) =>
        s?.copyWith(fontFamily: AppFonts.display, fontWeight: FontWeight.w700);

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: AppFonts.body,
      scaffoldBackgroundColor: GameColors.backgroundMiddle,
      textTheme: base.copyWith(
        displayLarge: display(base.displayLarge),
        displayMedium: display(base.displayMedium),
        displaySmall: display(base.displaySmall),
        headlineLarge: display(base.headlineLarge),
        headlineMedium: display(base.headlineMedium),
        headlineSmall: display(base.headlineSmall),
        titleLarge: display(base.titleLarge),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: GameColors.outlineNavy,
        contentTextStyle: const TextStyle(
          fontFamily: AppFonts.body,
          fontWeight: FontWeight.w800,
          fontSize: 15,
          color: Colors.white,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? Colors.white
              : const Color(0xFFB9BFD3),
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? GameColors.emerald
              : const Color(0xFFE7E9F2),
        ),
        trackOutlineColor: const WidgetStatePropertyAll(GameColors.outlineNavy),
        trackOutlineWidth: const WidgetStatePropertyAll(2),
      ),
      tooltipTheme: const TooltipThemeData(
        textStyle: TextStyle(
          fontFamily: AppFonts.body,
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
    );
  }

  /// Full-screen backdrop shared by every screen.
  static const BoxDecoration backgroundDecoration = BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        GameColors.backgroundTop,
        GameColors.backgroundMiddle,
        GameColors.backgroundBottom,
      ],
    ),
  );
}
