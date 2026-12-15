import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_router.dart';
import '../../app/app_services.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/game_colors.dart';
import '../../app/widgets/block_buddy.dart';
import '../../app/widgets/coin_pill.dart';
import '../../app/widgets/floating_blocks.dart';
import '../../app/widgets/game_logo.dart';
import '../../app/widgets/joy_button.dart';
import '../../game/models/game_mode.dart';
import '../../game/models/jewel_color.dart';
import '../../game/models/piece.dart';
import '../../game/models/piece_catalogue.dart';
import '../../game/widgets/piece_view.dart';
import '../../app/theme/typography.dart';

/// Home: logo, best score, coins, big PLAY button, and navigation to
/// Modes, Shop and Settings. Adventure is "Coming soon" until Phase 9.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  /// Window for the second Back press that exits the app.
  static const exitWindow = Duration(seconds: 2);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  DateTime? _lastBack;
  bool _launching = false;

  Future<void> _play() async {
    if (_launching) return; // ignore repeated taps
    _launching = true;
    await playClassic(context);
    _launching = false;
    if (mounted) setState(() {}); // refresh best score / in-progress state
  }

  Future<void> _open(Route<void> route) async {
    await Navigator.of(context).push(route);
    if (mounted) setState(() {});
  }

  void _onBack() {
    final now = DateTime.now();
    if (_lastBack != null &&
        now.difference(_lastBack!) < HomeScreen.exitWindow) {
      SystemNavigator.pop();
      return;
    }
    _lastBack = now;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Press back again to exit'),
          duration: HomeScreen.exitWindow,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final services = AppScope.of(context);
    final best = services.games.bestScore(GameMode.classic);
    final saved = services.games.loadActiveGame(GameMode.classic);
    final inProgress =
        saved != null && (saved.score > 0 || !saved.board.isEmpty);
    final animate =
        !services.reduceEffects && !MediaQuery.disableAnimationsOf(context);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack();
      },
      child: Scaffold(
        body: DecoratedBox(
          decoration: AppTheme.backgroundDecoration,
          child: Stack(
            fit: StackFit.expand,
            children: [
              FloatingBlocks(animate: animate),
              SafeArea(
                child: LayoutBuilder(
                  builder: (context, c) => SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: c.maxHeight),
                      child: IntrinsicHeight(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Column(
                            children: [
                              const SizedBox(height: 12),
                              _TopBar(
                                best: best,
                                coins: services.wallet.coins,
                                onCoins: () => _open(AppRoutes.shop()),
                                onHelp: () => _open(AppRoutes.howToPlay()),
                              ),
                              const Spacer(),
                              const GameLogo(size: 56),
                              const SizedBox(height: 20),
                              _SamplePieces(animate: animate),
                              const Spacer(),
                              JoyButton(
                                key: const ValueKey('play'),
                                label: inProgress ? 'CONTINUE' : 'PLAY',
                                icon: Icons.play_arrow_rounded,
                                height: 72,
                                fontSize: 28,
                                onPressed: _play,
                              ),
                              const SizedBox(height: 14),
                              const JoyButton(
                                key: ValueKey('adventure'),
                                label: 'ADVENTURE',
                                badge: 'Coming soon',
                                color: GameColors.amber,
                                icon: Icons.map_rounded,
                                height: 58,
                                fontSize: 20,
                                onPressed: null,
                              ),
                              const Spacer(),
                              _BottomActions(
                                onModes: () => _open(AppRoutes.modeSelect()),
                                onShop: () => _open(AppRoutes.shop()),
                                onSettings: () => _open(AppRoutes.settings()),
                              ),
                              const SizedBox(height: 16),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.best,
    required this.coins,
    required this.onCoins,
    required this.onHelp,
  });

  final int best;
  final int coins;
  final VoidCallback onCoins;
  final VoidCallback onHelp;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          // Both badges shrink together on very narrow phones.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Semantics(
                  label: 'Best score $best',
                  excludeSemantics: true,
                  child: DecoratedBox(
                    key: const ValueKey('home-best'),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: GameColors.outlineNavy,
                        width: 2.5,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(10, 6, 16, 6),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.emoji_events_rounded,
                            color: GameColors.amber,
                            size: 26,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '$best',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              fontFamily: AppFonts.display,
                              color: GameColors.outlineNavy,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                CoinPill(
                  key: const ValueKey('home-coins'),
                  coins: coins,
                  onTap: onCoins,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        RoundIconButton(
          icon: Icons.question_mark_rounded,
          tooltip: 'How to play',
          onPressed: onHelp,
        ),
      ],
    );
  }
}

/// Three decorative pieces that bob gently.
class _SamplePieces extends StatefulWidget {
  const _SamplePieces({required this.animate});

  final bool animate;

  @override
  State<_SamplePieces> createState() => _SamplePiecesState();
}

class _SamplePiecesState extends State<_SamplePieces>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  );

  static final _pieces = [
    Piece(id: 0, shape: PieceCatalogue.tPiece, color: JewelColor.sapphire),
    Piece(id: 1, shape: PieceCatalogue.square, color: JewelColor.ruby),
    Piece(id: 2, shape: PieceCatalogue.lPiece, color: JewelColor.topaz),
  ];

  @override
  void initState() {
    super.initState();
    if (widget.animate) _c.repeat();
  }

  @override
  void didUpdateWidget(_SamplePieces oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animate && !_c.isAnimating) _c.repeat();
    if (!widget.animate) _c.stop();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, child) {
          Widget bob(int i, Widget w) => Transform.translate(
            offset: Offset(0, math.sin((_c.value + i / 3) * 2 * math.pi) * 5),
            child: w,
          );
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              bob(0, PieceView(piece: _pieces[0], cellSize: 22)),
              bob(1, PieceView(piece: _pieces[1], cellSize: 22)),
              child!,
              bob(2, PieceView(piece: _pieces[2], cellSize: 22)),
            ],
          );
        },
        child: BlockBuddy(
          key: const ValueKey('home-buddy'),
          size: 78,
          animate: widget.animate,
        ),
      ),
    );
  }
}

class _BottomActions extends StatelessWidget {
  const _BottomActions({
    required this.onModes,
    required this.onShop,
    required this.onSettings,
  });

  final VoidCallback onModes;
  final VoidCallback onShop;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: JoyButton(
            key: const ValueKey('modes'),
            label: 'MODES',
            icon: Icons.grid_view_rounded,
            color: GameColors.sapphire,
            height: 72,
            fontSize: 15,
            iconAbove: true,
            onPressed: onModes,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: JoyButton(
            key: const ValueKey('shop'),
            label: 'SHOP',
            icon: Icons.storefront_rounded,
            color: GameColors.ruby,
            height: 72,
            fontSize: 15,
            iconAbove: true,
            onPressed: onShop,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: JoyButton(
            key: const ValueKey('settings'),
            label: 'SETTINGS',
            icon: Icons.settings_rounded,
            color: GameColors.amethyst,
            height: 72,
            fontSize: 15,
            iconAbove: true,
            onPressed: onSettings,
          ),
        ),
      ],
    );
  }
}
