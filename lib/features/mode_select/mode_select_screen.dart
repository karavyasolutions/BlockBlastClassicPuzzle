import 'package:material_ui/material_ui.dart';

import '../../app/app_router.dart';
import '../../app/app_services.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/game_colors.dart';
import '../../app/widgets/joy_button.dart';
import '../../game/models/game_mode.dart';
import '../../game/models/jewel_color.dart';
import '../../game/models/piece.dart';
import '../../game/models/piece_catalogue.dart';
import '../../game/models/piece_shape.dart';
import '../../game/widgets/piece_view.dart';
import '../../app/theme/typography.dart';

/// The four modes. Only Classic is playable so far; the others are shown
/// honestly as "Coming soon" until Phase 9.
class ModeSelectScreen extends StatefulWidget {
  const ModeSelectScreen({super.key});

  @override
  State<ModeSelectScreen> createState() => _ModeSelectScreenState();
}

class _ModeSelectScreenState extends State<ModeSelectScreen> {
  bool _launching = false;

  Future<void> _playClassic() async {
    if (_launching) return;
    _launching = true;
    await playClassic(context);
    _launching = false;
    if (mounted) setState(() {}); // best score may have changed
  }

  @override
  Widget build(BuildContext context) {
    final best = AppScope.of(context).games.bestScore(GameMode.classic);
    return Scaffold(
      body: DecoratedBox(
        decoration: AppTheme.backgroundDecoration,
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Row(
                  children: [
                    RoundIconButton(
                      icon: Icons.arrow_back_rounded,
                      tooltip: 'Back',
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                    const SizedBox(width: 16),
                    const Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Game Modes',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            fontFamily: AppFonts.display,
                            color: GameColors.outlineNavy,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _ModeCard(
                      key: const ValueKey('mode-classic'),
                      title: 'Classic',
                      description:
                          'Endless and relaxing. No timer — just beat your '
                          'best score!',
                      color: GameColors.emerald,
                      shape: PieceCatalogue.tPiece,
                      jewel: JewelColor.emerald,
                      detail: 'Best: $best',
                      onTap: _playClassic,
                    ),
                    _ModeCard(
                      key: const ValueKey('mode-adventure'),
                      title: 'Adventure',
                      description:
                          'Travel a map of levels with goals and stars.',
                      color: GameColors.amber,
                      shape: PieceCatalogue.lPiece,
                      jewel: JewelColor.amber,
                    ),
                    _ModeCard(
                      key: const ValueKey('mode-daily'),
                      title: 'Daily',
                      description:
                          'One new puzzle every day. Keep your streak going!',
                      color: GameColors.sapphire,
                      shape: PieceCatalogue.square,
                      jewel: JewelColor.sapphire,
                    ),
                    _ModeCard(
                      key: const ValueKey('mode-time-rush'),
                      title: 'Time Rush',
                      description:
                          '90 seconds on the clock. Every clear adds time!',
                      color: GameColors.ruby,
                      shape: PieceCatalogue.zigzag,
                      jewel: JewelColor.ruby,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({
    super.key,
    required this.title,
    required this.description,
    required this.color,
    required this.shape,
    required this.jewel,
    this.detail,
    this.onTap,
  });

  final String title;
  final String description;
  final Color color;
  final PieceShape shape;
  final JewelColor jewel;
  final String? detail;

  /// `null` = not available yet ("Coming soon").
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final available = onTap != null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Semantics(
        button: available,
        enabled: available,
        label: available ? '$title. $description' : '$title, coming soon',
        excludeSemantics: true,
        child: Opacity(
          opacity: available ? 1 : 0.7,
          child: Material(
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
              side: const BorderSide(color: GameColors.outlineNavy, width: 2.5),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      width: 96,
                      color: color.withValues(alpha: 0.25),
                      alignment: Alignment.center,
                      child: PieceView(
                        piece: Piece(id: 0, shape: shape, color: jewel),
                        cellSize: 20,
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    title,
                                    style: const TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w900,
                                      fontFamily: AppFonts.display,
                                      color: GameColors.outlineNavy,
                                    ),
                                  ),
                                ),
                                if (available)
                                  Icon(
                                    Icons.play_circle_fill_rounded,
                                    color: color,
                                    size: 32,
                                  )
                                else
                                  const _Chip('Coming soon'),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              description,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: GameColors.outlineNavy,
                              ),
                            ),
                            if (detail != null) ...[
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.emoji_events_rounded,
                                    color: GameColors.amber,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    detail!,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: GameColors.outlineNavy,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: GameColors.backgroundMiddle,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: GameColors.outlineNavy,
          ),
        ),
      ),
    );
  }
}
