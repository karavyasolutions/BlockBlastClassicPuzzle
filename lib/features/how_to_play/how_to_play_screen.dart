import '../../app/widgets/ad_banner.dart';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_router.dart';
import '../../app/app_services.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/game_colors.dart';
import '../../app/widgets/joy_button.dart';
import '../../game/logic/drop_targeting.dart';
import '../../game/models/board.dart';
import '../../game/models/grid_point.dart';
import '../../game/models/jewel_color.dart';
import '../../game/models/piece_catalogue.dart';
import '../../game/widgets/game_board.dart';
import '../../app/theme/typography.dart';

/// Three-card tutorial using real board/ghost rendering.
///
/// On first launch "Got it!" starts the first game (with Home underneath);
/// when reopened it just returns.
class HowToPlayScreen extends StatefulWidget {
  const HowToPlayScreen({super.key, this.firstLaunch = false});

  final bool firstLaunch;

  @override
  State<HowToPlayScreen> createState() => _HowToPlayScreenState();
}

class _HowToPlayScreenState extends State<HowToPlayScreen> {
  final _pages = PageController();
  int _page = 0;
  bool _done = false;

  static final _cards = <_TutorialCard>[
    _TutorialCard(
      title: 'Drag a piece onto the grid',
      text: 'Pick a piece from the tray and drop it on empty squares.',
      board: _board(const ['.....', '.....', '#....', '##..#', '###.#']),
      preview: DropPreview(
        shape: PieceCatalogue.tPiece,
        color: JewelColor.sapphire,
        origin: const GridPoint(1, 0),
        isValid: true,
      ),
      icon: Icons.touch_app_rounded,
    ),
    _TutorialCard(
      title: 'Fill a line to clear it',
      text:
          'Complete a whole row or column and it disappears. '
          'Clear several at once for bonus points!',
      board: _board(const ['.....', '#.#..', '###..', '#.#.#', '##.##']),
      preview: DropPreview(
        shape: PieceCatalogue.domino,
        color: JewelColor.topaz,
        origin: const GridPoint(3, 2),
        isValid: true,
        lineCells: {for (var x = 0; x < 5; x++) GridPoint(x, 2)},
      ),
      icon: Icons.auto_awesome_rounded,
    ),
    _TutorialCard(
      title: 'Game over when nothing fits',
      text:
          'Pieces can’t be rotated, so plan ahead and keep space free. '
          'The game ends when no piece fits.',
      board: _board(const ['##.##', '#.###', '##.#.', '.###.', '##.##']),
      preview: DropPreview(
        shape: PieceCatalogue.square,
        color: JewelColor.ruby,
        origin: const GridPoint(1, 1),
        isValid: false,
      ),
      icon: Icons.block_rounded,
    ),
  ];

  static Board _board(List<String> rows) {
    const colors = JewelColor.values;
    return Board.empty(width: 5, height: 5).withCells({
      for (var y = 0; y < rows.length; y++)
        for (var x = 0; x < rows[y].length; x++)
          if (rows[y][x] == '#') GridPoint(x, y): colors[(x * 2 + y) % 7],
    });
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  bool get _isLast => _page == _cards.length - 1;

  void _next() {
    if (!_isLast) {
      _pages.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
      return;
    }
    _finish(startGame: true);
  }

  Future<void> _finish({required bool startGame}) async {
    if (_done) return;
    _done = true;
    final services = AppScope.of(context);
    final navigator = Navigator.of(context);
    if (!widget.firstLaunch) {
      navigator.pop();
      return;
    }
    await services.settings.markTutorialSeen();
    navigator.pushReplacement(AppRoutes.home());
    if (startGame) {
      navigator.push(AppRoutes.classicGame(services, startNew: false));
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // On first launch Back skips to Home instead of closing the app.
      canPop: !widget.firstLaunch,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _finish(startGame: false);
      },
      child: Scaffold(
        bottomNavigationBar: const AdBanner(),
        body: DecoratedBox(
          decoration: AppTheme.backgroundDecoration,
          child: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Row(
                    children: [
                      if (!widget.firstLaunch)
                        RoundIconButton(
                          icon: Icons.close_rounded,
                          tooltip: 'Close',
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      const Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'How to Play',
                            style: TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w900,
                              fontFamily: AppFonts.display,
                              color: GameColors.outlineNavy,
                            ),
                          ),
                        ),
                      ),
                      if (!widget.firstLaunch) const SizedBox(width: 48),
                    ],
                  ),
                ),
                Expanded(
                  child: PageView(
                    controller: _pages,
                    onPageChanged: (i) => setState(() => _page = i),
                    children: [for (final c in _cards) _CardView(card: c)],
                  ),
                ),
                _Dots(count: _cards.length, index: _page),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
                  child: JoyButton(
                    key: const ValueKey('tutorial-next'),
                    label: _isLast ? 'GOT IT!' : 'NEXT',
                    icon: _isLast
                        ? Icons.check_rounded
                        : Icons.arrow_forward_rounded,
                    onPressed: _next,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TutorialCard {
  _TutorialCard({
    required this.title,
    required this.text,
    required this.board,
    required this.preview,
    required this.icon,
  });

  final String title;
  final String text;
  final Board board;
  final DropPreview preview;
  final IconData icon;

  /// Created once; the cards live for the app's lifetime.
  late final ValueListenable<DropPreview?> previewListenable =
      ValueNotifier<DropPreview?>(preview);
}

class _CardView extends StatelessWidget {
  const _CardView({required this.card});

  final _TutorialCard card;

  @override
  Widget build(BuildContext context) {
    // Small phones (plus the banner ad) need tighter spacing.
    final compact = MediaQuery.sizeOf(context).height < 640;
    return Padding(
      padding: EdgeInsets.all(compact ? 10 : 20),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: GameColors.outlineNavy, width: 3),
        ),
        child: Padding(
          padding: EdgeInsets.all(compact ? 12 : 20),
          child: Column(
            children: [
              Expanded(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    AspectRatio(
                      aspectRatio: 1,
                      child: GameBoard(
                        board: card.board,
                        preview: card.previewListenable,
                      ),
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: CircleAvatar(
                        radius: 26,
                        backgroundColor: GameColors.topaz,
                        child: Icon(
                          card.icon,
                          color: GameColors.outlineNavy,
                          size: 30,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: compact ? 8 : 16),
              Text(
                card.title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  fontFamily: AppFonts.display,
                  color: GameColors.outlineNavy,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                card.text,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: GameColors.outlineNavy,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.index});

  final int count;
  final int index;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Step ${index + 1} of $count',
      excludeSemantics: true,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < count; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.symmetric(horizontal: 4),
              width: i == index ? 24 : 10,
              height: 10,
              decoration: BoxDecoration(
                color: i == index ? GameColors.sapphire : Colors.white,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: GameColors.outlineNavy, width: 2),
              ),
            ),
        ],
      ),
    );
  }
}
