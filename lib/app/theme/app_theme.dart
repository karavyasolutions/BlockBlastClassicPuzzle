import 'package:material_ui/material_ui.dart';

import 'game_colors.dart';

/// Bright, friendly light theme. A dark theme is intentionally not provided
/// as the default visual direction.
abstract final class AppTheme {
  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: GameColors.sapphire,
      brightness: Brightness.light,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: GameColors.backgroundMiddle,
      textTheme: Typography.blackMountainView.apply(
        bodyColor: GameColors.outlineNavy,
        displayColor: GameColors.outlineNavy,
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
