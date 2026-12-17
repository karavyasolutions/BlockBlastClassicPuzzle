import '../../app/widgets/ad_banner.dart';

import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/game_colors.dart';
import '../../app/theme/typography.dart';
import '../../app/widgets/coin_pill.dart';
import '../../app/widgets/joy_button.dart';
import '../../data/models/shop_catalog.dart';
import '../../data/repositories/wallet_repository.dart';
import '../../game/models/power_up.dart';
import '../../game/rendering/block_theme.dart';
import '../../game/widgets/theme_swatch.dart';
import 'not_enough_coins_dialog.dart';
import 'power_up_icon.dart';

enum ShopTab { themes, powerUps }

/// Shop: spend coins on block themes and power-ups.
///
/// Coins come from the one-time welcome gift (and, later, rewarded ads).
/// Every purchase is confirmed first, and coins are only taken when the
/// purchase succeeds.
class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key, this.initialTab = ShopTab.themes});

  final ShopTab initialTab;

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  late ShopTab _tab = widget.initialTab;

  /// Blocks a second purchase while a confirm dialog is open.
  bool _busy = false;

  Future<bool> _confirm(String what, int price) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => BuyConfirmDialog(what: what, price: price),
    );
    return ok ?? false;
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
  }

  Future<void> _notEnough(String item, int price) async {
    if (_busy) return;
    _busy = true;
    await showNotEnoughCoins(context, item: item, price: price);
    _busy = false;
  }

  Future<void> _watchAd() async {
    if (_busy) return;
    _busy = true;
    final services = AppScope.of(context);
    final coins = await services.watchAdForCoins();
    _busy = false;
    if (!mounted) return;
    if (coins > 0) {
      services.audio.purchase();
      _toast('+$coins coins! Thanks for watching.');
    } else {
      _toast('No coins this time: the ad was closed early.');
    }
  }

  Future<void> _buyTheme(BlockTheme theme) async {
    if (_busy) return;
    final services = AppScope.of(context);
    final price = ShopCatalog.themePrice(theme.id)!;
    if (!services.wallet.canAfford(price)) {
      return _notEnough('${theme.name} theme', price);
    }
    _busy = true;
    final ok = await _confirm('${theme.name} theme', price);
    _busy = false;
    if (!ok || !mounted) return;
    switch (services.wallet.buyTheme(theme.id)) {
      case PurchaseResult.purchased:
        services.audio.purchase();
        services.equipTheme(theme.id);
        _toast('${theme.name} unlocked! Your blocks look brand new.');
      case PurchaseResult.notEnoughCoins:
        await _notEnough('${theme.name} theme', price);
      case PurchaseResult.alreadyOwned:
      case PurchaseResult.unknownItem:
        break;
    }
  }

  Future<void> _buyPowerUp(PowerUp powerUp) async {
    if (_busy) return;
    final services = AppScope.of(context);
    if (!services.wallet.canAfford(powerUp.price)) {
      return _notEnough('A ${powerUp.label}', powerUp.price);
    }
    _busy = true;
    final ok = await _confirm('1 ${powerUp.label}', powerUp.price);
    _busy = false;
    if (!ok || !mounted) return;
    if (services.wallet.buyPowerUp(powerUp) == PurchaseResult.purchased) {
      services.audio.purchase();
      _toast('You got a ${powerUp.label}! Use it during a game.');
    } else {
      await _notEnough('A ${powerUp.label}', powerUp.price);
    }
  }

  @override
  Widget build(BuildContext context) {
    final services = AppScope.of(context);
    final wallet = services.wallet;
    return Scaffold(
      bottomNavigationBar: const AdBanner(),
      body: DecoratedBox(
        decoration: AppTheme.backgroundDecoration,
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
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
                          'Shop',
                          style: TextStyle(
                            fontFamily: AppFonts.display,
                            fontSize: 30,
                            fontWeight: FontWeight.w700,
                            color: GameColors.outlineNavy,
                          ),
                        ),
                      ),
                    ),
                    CoinPill(
                      key: const ValueKey('shop-coins'),
                      coins: wallet.coins,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _TabSwitch(
                  tab: _tab,
                  onChanged: (t) => setState(() => _tab = t),
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  children: [
                    ValueListenableBuilder<bool>(
                      valueListenable: services.ads.rewardedReady,
                      builder: (context, ready, _) => ready
                          ? _WatchAdCard(onWatch: _watchAd)
                          : const SizedBox.shrink(),
                    ),
                    ...switch (_tab) {
                      ShopTab.themes => [
                        for (final theme in BlockTheme.all)
                          _ThemeCard(
                            theme: theme.withSymbols(
                              services.settings.value.colorBlindSymbols,
                            ),
                            price: ShopCatalog.themePrice(theme.id)!,
                            owned: wallet.ownsTheme(theme.id),
                            equipped:
                                services.settings.value.blockThemeId ==
                                theme.id,
                            onBuy: () => _buyTheme(theme),
                            onEquip: () => services.equipTheme(theme.id),
                          ),
                      ],
                      ShopTab.powerUps => [
                        for (final p in PowerUp.values)
                          _PowerUpCard(
                            powerUp: p,
                            owned: wallet.stock(p),
                            onBuy: () => _buyPowerUp(p),
                          ),
                        const _Hint(
                          'Each power-up can be used once per game. Find them '
                          'under the board while you play.',
                        ),
                      ],
                    },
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

class _TabSwitch extends StatelessWidget {
  const _TabSwitch({required this.tab, required this.onChanged});

  final ShopTab tab;
  final ValueChanged<ShopTab> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget button(ShopTab t, String label, IconData icon) {
      final selected = t == tab;
      return Expanded(
        child: Semantics(
          button: true,
          selected: selected,
          label: label,
          excludeSemantics: true,
          child: GestureDetector(
            key: ValueKey('tab-${t.name}'),
            onTap: () => onChanged(t),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              height: 46,
              decoration: BoxDecoration(
                color: selected ? GameColors.amethyst : Colors.white,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: GameColors.outlineNavy, width: 2.5),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        icon,
                        color: selected ? Colors.white : GameColors.outlineNavy,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        label,
                        style: TextStyle(
                          fontFamily: AppFonts.display,
                          fontWeight: FontWeight.w700,
                          fontSize: 18,
                          color: selected
                              ? Colors.white
                              : GameColors.outlineNavy,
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

    return Row(
      children: [
        button(ShopTab.themes, 'Themes', Icons.palette_rounded),
        const SizedBox(width: 10),
        button(ShopTab.powerUps, 'Power-ups', Icons.bolt_rounded),
      ],
    );
  }
}

/// Rounded white card used for every shop item.
class _ItemCard extends StatelessWidget {
  const _ItemCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: GameColors.outlineNavy, width: 3),
        ),
        child: Padding(padding: const EdgeInsets.all(12), child: child),
      ),
    );
  }
}

class _ThemeCard extends StatelessWidget {
  const _ThemeCard({
    required this.theme,
    required this.price,
    required this.owned,
    required this.equipped,
    required this.onBuy,
    required this.onEquip,
  });

  final BlockTheme theme;
  final int price;
  final bool owned;
  final bool equipped;
  final VoidCallback onBuy;
  final VoidCallback onEquip;

  @override
  Widget build(BuildContext context) {
    final Widget action;
    if (equipped) {
      action = JoyButton(
        key: ValueKey('shop-theme-${theme.id}'),
        label: 'IN USE',
        icon: Icons.check_rounded,
        color: GameColors.emerald,
        height: 50,
        fontSize: 17,
        onPressed: null,
      );
    } else if (owned) {
      action = JoyButton(
        key: ValueKey('shop-theme-${theme.id}'),
        label: 'USE',
        icon: Icons.brush_rounded,
        color: GameColors.sapphire,
        height: 50,
        fontSize: 17,
        onPressed: onEquip,
      );
    } else {
      action = _PriceButton(
        key: ValueKey('shop-theme-${theme.id}'),
        price: price,
        onPressed: onBuy,
      );
    }
    return _ItemCard(
      child: Row(
        children: [
          SizedBox(
            width: 130,
            height: 96,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: ThemeSwatch(theme: theme, dimmed: !owned),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  theme.name,
                  style: const TextStyle(
                    fontFamily: AppFonts.display,
                    fontWeight: FontWeight.w700,
                    fontSize: 22,
                    color: GameColors.outlineNavy,
                  ),
                ),
                Text(
                  owned ? 'Owned' : 'Unlock this look',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: GameColors.outlineNavy,
                  ),
                ),
                const SizedBox(height: 8),
                action,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PowerUpCard extends StatelessWidget {
  const _PowerUpCard({
    required this.powerUp,
    required this.owned,
    required this.onBuy,
  });

  final PowerUp powerUp;
  final int owned;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context) {
    return _ItemCard(
      child: Row(
        children: [
          PowerUpIcon(powerUp: powerUp, size: 72),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  powerUp.label,
                  style: const TextStyle(
                    fontFamily: AppFonts.display,
                    fontWeight: FontWeight.w700,
                    fontSize: 22,
                    color: GameColors.outlineNavy,
                  ),
                ),
                Text(
                  powerUp.description,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: GameColors.outlineNavy,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'You have: $owned',
                  key: ValueKey('shop-stock-${powerUp.id}'),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: GameColors.amethyst,
                  ),
                ),
                const SizedBox(height: 8),
                _PriceButton(
                  key: ValueKey('shop-buy-${powerUp.id}'),
                  price: powerUp.price,
                  onPressed: onBuy,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "BUY 150" button. Always tappable: when the player can't afford it, the
/// tap explains how many coins are missing.
class _PriceButton extends StatelessWidget {
  const _PriceButton({super.key, required this.price, required this.onPressed});

  final int price;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final canAfford = AppScope.of(context).wallet.canAfford(price);
    return JoyButton(
      label: 'BUY $price',
      leading: (size) => CoinIcon(size: size),
      color: canAfford ? GameColors.amber : const Color(0xFFB9BFD3),
      height: 50,
      fontSize: 17,
      onPressed: onPressed,
    );
  }
}

/// "Watch a short ad, get 10 coins" offer. Only shown while an ad is ready,
/// and only plays when the player taps it.
class _WatchAdCard extends StatelessWidget {
  const _WatchAdCard({required this.onWatch});

  final VoidCallback onWatch;

  @override
  Widget build(BuildContext context) {
    return _ItemCard(
      child: Row(
        children: [
          const CoinIcon(size: 56),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Free coins!',
                  style: TextStyle(
                    fontFamily: AppFonts.display,
                    fontWeight: FontWeight.w700,
                    fontSize: 22,
                    color: GameColors.outlineNavy,
                  ),
                ),
                Text(
                  'Watch a short ad to get ${ShopCatalog.adRewardCoins} coins',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: GameColors.outlineNavy,
                  ),
                ),
                const SizedBox(height: 8),
                JoyButton(
                  key: const ValueKey('shop-watch-ad'),
                  label: 'WATCH AD +${ShopCatalog.adRewardCoins}',
                  icon: Icons.ondemand_video_rounded,
                  color: GameColors.emerald,
                  height: 50,
                  fontSize: 17,
                  onPressed: onWatch,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: GameColors.outlineNavy,
        ),
      ),
    );
  }
}

/// "Buy X for N coins?" confirmation; pops `true` when confirmed.
class BuyConfirmDialog extends StatelessWidget {
  const BuyConfirmDialog({super.key, required this.what, required this.price});

  final String what;
  final int price;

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
            const CoinIcon(size: 48),
            const SizedBox(height: 10),
            Text(
              'Buy $what?',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                fontFamily: AppFonts.display,
                color: GameColors.outlineNavy,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'It costs $price coins.',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: GameColors.outlineNavy,
              ),
            ),
            const SizedBox(height: 20),
            JoyButton(
              key: const ValueKey('confirm-buy'),
              label: 'YES, BUY IT!',
              icon: Icons.shopping_basket_rounded,
              color: GameColors.emerald,
              onPressed: () => Navigator.of(context).pop(true),
            ),
            const SizedBox(height: 12),
            JoyButton(
              key: const ValueKey('cancel-buy'),
              label: 'NOT NOW',
              color: GameColors.sapphire,
              height: 52,
              fontSize: 17,
              onPressed: () => Navigator.of(context).pop(false),
            ),
          ],
        ),
      ),
    );
  }
}
