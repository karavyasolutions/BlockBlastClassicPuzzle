import 'package:material_ui/material_ui.dart';

import '../features/gameplay/gameplay_screen.dart';
import '../features/home/home_screen.dart';
import '../features/how_to_play/how_to_play_screen.dart';
import '../features/privacy/privacy_policy_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/shop/shop_screen.dart';
import '../game/models/game_mode.dart';
import 'app_services.dart';
import 'theme/game_colors.dart';
import 'widgets/joy_button.dart';
import 'theme/typography.dart';

/// All app routes in one place.
abstract final class AppRoutes {
  static Route<void> home() => _fade(const HomeScreen());

  static Route<void> settings() =>
      MaterialPageRoute(builder: (_) => const SettingsScreen());

  static Route<void> shop({ShopTab tab = ShopTab.themes}) =>
      MaterialPageRoute(builder: (_) => ShopScreen(initialTab: tab));

  static Route<void> privacyPolicy() =>
      MaterialPageRoute(builder: (_) => const PrivacyPolicyScreen());

  static Route<void> howToPlay({bool firstLaunch = false}) => MaterialPageRoute(
    builder: (_) => HowToPlayScreen(firstLaunch: firstLaunch),
  );

  static Route<void> classicGame(
    AppServices services, {
    required bool startNew,
  }) => MaterialPageRoute(
    // Reads settings through the scope so changes apply immediately.
    builder: (context) {
      final settings = AppScope.of(context).settings.value;
      return GameplayScreen(
        repository: services.games,
        startNew: startNew,
        reduceEffects: settings.reduceEffects,
        showDropPreview: settings.showDropPreview,
        lift: settings.pieceLift,
      );
    },
  );

  static Route<void> _fade(Widget page) => PageRouteBuilder(
    transitionDuration: const Duration(milliseconds: 350),
    pageBuilder: (_, _, _) => page,
    transitionsBuilder: (_, animation, _, child) =>
        FadeTransition(opacity: animation, child: child),
  );
}

enum _ResumeChoice { resume, newGame }

/// Starts Classic: if a game is in progress, asks Continue / New Game first.
/// Completes when the player leaves the game screen.
Future<void> playClassic(BuildContext context) async {
  final services = AppScope.of(context);
  final saved = services.games.loadActiveGame(GameMode.classic);
  var startNew = false;
  if (saved != null && (saved.score > 0 || !saved.board.isEmpty)) {
    final choice = await showDialog<_ResumeChoice>(
      context: context,
      builder: (context) => _ContinueDialog(score: saved.score),
    );
    if (choice == null) return; // dismissed
    startNew = choice == _ResumeChoice.newGame;
  }
  if (!context.mounted) return;
  await Navigator.of(context)
      .push(AppRoutes.classicGame(services, startNew: startNew));
}

class _ContinueDialog extends StatelessWidget {
  const _ContinueDialog({required this.score});

  final int score;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
        side: const BorderSide(color: GameColors.outlineNavy, width: 3),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Welcome back!',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                fontFamily: AppFonts.display,
                color: GameColors.outlineNavy,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'You have a game in progress with $score points.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: GameColors.outlineNavy,
              ),
            ),
            const SizedBox(height: 20),
            JoyButton(
              key: const ValueKey('continue-game'),
              label: 'CONTINUE',
              icon: Icons.play_arrow_rounded,
              onPressed: () => Navigator.of(context).pop(_ResumeChoice.resume),
            ),
            const SizedBox(height: 12),
            JoyButton(
              key: const ValueKey('new-game'),
              label: 'NEW GAME',
              color: GameColors.amber,
              height: 56,
              fontSize: 18,
              icon: Icons.refresh_rounded,
              onPressed: () => Navigator.of(context).pop(_ResumeChoice.newGame),
            ),
          ],
        ),
      ),
    );
  }
}
