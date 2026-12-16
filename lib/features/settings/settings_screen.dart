import '../../app/widgets/ad_banner.dart';

import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../app/app_router.dart';
import '../../app/app_services.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/game_colors.dart';
import '../../app/theme/typography.dart';
import '../../app/widgets/block_buddy.dart';
import '../../app/widgets/coin_pill.dart';
import '../../app/widgets/joy_button.dart';
import '../../data/models/game_settings.dart';
import '../../data/models/shop_catalog.dart';
import '../../game/controllers/drag_controller.dart';
import '../../game/models/grid_point.dart';
import '../../game/models/jewel_color.dart';
import '../../game/models/piece.dart';
import '../../game/models/piece_shape.dart';
import '../../game/rendering/block_theme.dart';
import '../../game/widgets/piece_view.dart';
import '../../game/widgets/theme_swatch.dart';

/// Player settings. Every change is saved and applied immediately.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final services = AppScope.of(context);
    final s = services.settings.value;
    void set(GameSettings Function(GameSettings) change) =>
        services.settings.update(change);

    return Scaffold(
      bottomNavigationBar: const AdBanner(),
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
                          'Settings',
                          style: TextStyle(
                            fontFamily: AppFonts.display,
                            fontSize: 30,
                            fontWeight: FontWeight.w700,
                            color: GameColors.outlineNavy,
                          ),
                        ),
                      ),
                    ),
                    BlockBuddy(
                      size: 44,
                      color: JewelColor.aqua,
                      animate: !s.reduceEffects,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: [
                    _Section(
                      title: 'Sound',
                      color: GameColors.amethyst,
                      children: [
                        _Toggle(
                          key: const ValueKey('setting-sound'),
                          icon: Icons.volume_up_rounded,
                          color: GameColors.amethyst,
                          title: 'Sound effects',
                          value: s.soundEffects,
                          onChanged: (v) =>
                              set((x) => x.copyWith(soundEffects: v)),
                        ),
                        _Toggle(
                          key: const ValueKey('setting-music'),
                          icon: Icons.music_note_rounded,
                          color: GameColors.ruby,
                          title: 'Music',
                          value: s.music,
                          onChanged: (v) => set((x) => x.copyWith(music: v)),
                        ),
                        _Toggle(
                          key: const ValueKey('setting-vibration'),
                          icon: Icons.vibration_rounded,
                          color: GameColors.amber,
                          title: 'Vibration',
                          value: s.vibration,
                          onChanged: (v) =>
                              set((x) => x.copyWith(vibration: v)),
                        ),
                      ],
                    ),
                    _Section(
                      title: 'Gameplay',
                      color: GameColors.emerald,
                      children: [
                        _Toggle(
                          key: const ValueKey('setting-preview'),
                          icon: Icons.grid_on_rounded,
                          color: GameColors.emerald,
                          title: 'Show drop preview',
                          subtitle: 'See where a piece will land',
                          value: s.showDropPreview,
                          onChanged: (v) =>
                              set((x) => x.copyWith(showDropPreview: v)),
                        ),
                        _LiftPicker(
                          value: s.pieceLift,
                          onChanged: (v) =>
                              set((x) => x.copyWith(pieceLift: v)),
                        ),
                      ],
                    ),
                    _Section(
                      title: 'Accessibility',
                      color: GameColors.sapphire,
                      children: [
                        _Toggle(
                          key: const ValueKey('setting-colorblind'),
                          icon: Icons.category_rounded,
                          color: GameColors.sapphire,
                          title: 'Colour-blind symbols',
                          subtitle: 'Add a shape to every block colour',
                          value: s.colorBlindSymbols,
                          onChanged: (v) =>
                              set((x) => x.copyWith(colorBlindSymbols: v)),
                          trailingPreview: s.colorBlindSymbols
                              ? const _SymbolPreview()
                              : null,
                        ),
                        _Toggle(
                          key: const ValueKey('setting-reduce-effects'),
                          icon: Icons.spa_rounded,
                          color: GameColors.aqua,
                          title: 'Reduce effects',
                          subtitle: 'Calmer: no flashes, sparkles or motion',
                          value: s.reduceEffects,
                          onChanged: (v) =>
                              set((x) => x.copyWith(reduceEffects: v)),
                        ),
                      ],
                    ),
                    _Section(
                      title: 'Block theme',
                      color: GameColors.topaz,
                      children: [
                        _ThemePicker(
                          selectedId: s.blockThemeId,
                          symbols: s.colorBlindSymbols,
                          owns: services.wallet.ownsTheme,
                          onSelected: services.equipTheme,
                          onLocked: (_) =>
                              Navigator.of(context).push(AppRoutes.shop()),
                        ),
                        const Padding(
                          padding: EdgeInsets.fromLTRB(4, 8, 4, 0),
                          child: Text(
                            'Themes only change how blocks look — never the '
                            'rules. Tap a locked theme to buy it in the Shop.',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    _Section(
                      title: 'Help & info',
                      color: GameColors.amber,
                      children: [
                        _LinkRow(
                          key: const ValueKey('setting-how-to-play'),
                          icon: Icons.lightbulb_rounded,
                          color: GameColors.amber,
                          title: 'How to Play',
                          onTap: () =>
                              Navigator.of(context).push(AppRoutes.howToPlay()),
                        ),
                        _LinkRow(
                          key: const ValueKey('setting-privacy'),
                          icon: Icons.shield_rounded,
                          color: GameColors.emerald,
                          title: 'Privacy Policy',
                          onTap: () =>
                              Navigator.of(context)
                                  .push(AppRoutes.privacyPolicy()),
                        ),
                        const _VersionRow(),
                      ],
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

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.color,
    required this.children,
  });

  final String title;
  final Color color;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: GameColors.outlineNavy, width: 2.5),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 3,
                    ),
                    child: Text(
                      title.toUpperCase(),
                      style: TextStyle(
                        fontFamily: AppFonts.display,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                        // Readable on every chip colour (yellow needs navy).
                        color: color.computeLuminance() > 0.4
                            ? GameColors.outlineNavy
                            : Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}

class _IconBadge extends StatelessWidget {
  const _IconBadge(this.icon, this.color);

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 40,
    height: 40,
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.18),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Icon(icon, color: Color.lerp(color, Colors.black, 0.15)),
  );
}

class _Toggle extends StatelessWidget {
  const _Toggle({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.trailingPreview,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final Widget? trailingPreview;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => onChanged(!value),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                _IconBadge(icon, color),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (subtitle != null)
                        Text(
                          subtitle!,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: GameColors.outlineNavy.withValues(
                              alpha: 0.7,
                            ),
                          ),
                        ),
                      ?trailingPreview,
                    ],
                  ),
                ),
                Switch(value: value, onChanged: onChanged),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LiftPicker extends StatelessWidget {
  const _LiftPicker({required this.value, required this.onChanged});

  final PieceLift value;
  final ValueChanged<PieceLift> onChanged;

  static const _labels = {
    PieceLift.low: 'Low',
    PieceLift.medium: 'Medium',
    PieceLift.high: 'High',
  };

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              _IconBadge(Icons.pan_tool_alt_rounded, GameColors.ruby),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Piece lift',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'How high a piece floats above your finger',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final lift in PieceLift.values) ...[
                Expanded(
                  child: _Pill(
                    key: ValueKey('lift-${lift.name}'),
                    label: _labels[lift]!,
                    selected: lift == value,
                    onTap: () => onChanged(lift),
                  ),
                ),
                if (lift != PieceLift.values.last) const SizedBox(width: 8),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: selected ? GameColors.sapphire : const Color(0xFFF0F2FA),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999),
          side: const BorderSide(color: GameColors.outlineNavy, width: 2),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: SizedBox(
            height: 48,
            child: Center(
              child: Text(
                label,
                style: TextStyle(
                  fontFamily: AppFonts.display,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                  color: selected ? Colors.white : GameColors.outlineNavy,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SymbolPreview extends StatelessWidget {
  const _SymbolPreview();

  @override
  Widget build(BuildContext context) {
    final theme = BlockThemeScope.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Wrap(
        spacing: 4,
        children: [
          for (final c in JewelColor.values)
            PieceView(
              piece: Piece(id: 0, shape: _single, color: c),
              cellSize: 26,
              palette: theme.withSymbols(true),
            ),
        ],
      ),
    );
  }
}

/// A one-block shape used only for the symbol preview (not playable; not
/// part of the catalogue).
final _single = PieceShape(
  id: 'preview_single',
  name: 'Single',
  cells: const [GridPoint(0, 0)],
  sizeGroup: SizeGroup.small,
);

class _ThemePicker extends StatelessWidget {
  const _ThemePicker({
    required this.selectedId,
    required this.symbols,
    required this.owns,
    required this.onSelected,
    required this.onLocked,
  });

  final String selectedId;
  final bool symbols;
  final bool Function(String id) owns;
  final ValueChanged<String> onSelected;

  /// Tapped a theme the player hasn't bought yet.
  final ValueChanged<String> onLocked;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1.25,
        children: [
          for (final theme in BlockTheme.all)
            _ThemeTile(
              theme: theme.withSymbols(symbols),
              selected: theme.id == selectedId,
              lockedPrice: owns(theme.id)
                  ? null
                  : ShopCatalog.themePrice(theme.id),
              onTap: () =>
                  owns(theme.id) ? onSelected(theme.id) : onLocked(theme.id),
            ),
        ],
      ),
    );
  }
}

class _ThemeTile extends StatelessWidget {
  const _ThemeTile({
    required this.theme,
    required this.selected,
    required this.lockedPrice,
    required this.onTap,
  });

  final BlockTheme theme;
  final bool selected;

  /// Price shown on a locked (not yet bought) theme; `null` when owned.
  final int? lockedPrice;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final locked = lockedPrice != null;
    return Semantics(
      button: true,
      selected: selected,
      label: locked
          ? '${theme.name} theme, locked, $lockedPrice coins'
          : '${theme.name} theme${selected ? ', selected' : ''}',
      excludeSemantics: true,
      child: Material(
        key: ValueKey('theme-${theme.id}'),
        color: theme.boardBottom,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: selected ? GameColors.emerald : GameColors.outlineNavy,
            width: selected ? 4 : 2.5,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: [
              Positioned.fill(
                child: ThemeSwatch(theme: theme, dimmed: locked),
              ),
              if (selected)
                const Positioned(
                  top: 6,
                  right: 6,
                  child: CircleAvatar(
                    radius: 13,
                    backgroundColor: GameColors.emerald,
                    child: Icon(
                      Icons.check_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                ),
              if (locked)
                Positioned(
                  top: 6,
                  right: 6,
                  child: _PriceTag(
                    key: ValueKey('theme-lock-${theme.id}'),
                    price: lockedPrice!,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "🔒 150 ¢" badge on a locked theme.
class _PriceTag extends StatelessWidget {
  const _PriceTag({super.key, required this.price});

  final int price;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: GameColors.outlineNavy, width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(6, 3, 8, 3),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.lock_rounded,
              size: 16,
              color: GameColors.outlineNavy,
            ),
            const SizedBox(width: 4),
            const CoinIcon(size: 16),
            const SizedBox(width: 3),
            Text(
              '$price',
              style: const TextStyle(
                fontFamily: AppFonts.display,
                fontWeight: FontWeight.w700,
                fontSize: 14,
                color: GameColors.outlineNavy,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: SizedBox(
        height: 60,
        child: Row(
          children: [
            _IconBadge(icon, color),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const Icon(Icons.chevron_right_rounded, size: 28),
          ],
        ),
      ),
    );
  }
}

class _VersionRow extends StatefulWidget {
  const _VersionRow();

  @override
  State<_VersionRow> createState() => _VersionRowState();
}

class _VersionRowState extends State<_VersionRow> {
  // Looked up once; the screen rebuilds on every settings change.
  late final Future<PackageInfo> _info = PackageInfo.fromPlatform();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PackageInfo>(
      future: _info,
      builder: (context, snap) {
        final info = snap.data;
        return SizedBox(
          height: 48,
          child: Row(
            children: [
              const _IconBadge(Icons.info_rounded, GameColors.sapphire),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Version',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
              ),
              Text(
                info == null ? '' : '${info.version} (${info.buildNumber})',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
