import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../app/theme/game_colors.dart';
import '../../app/theme/typography.dart';
import '../../app/widgets/coin_pill.dart';
import '../../app/widgets/joy_button.dart';
import '../../data/models/shop_catalog.dart';

/// Shows the "Not enough coins!" popup for [item] costing [price]. When a
/// rewarded ad is ready, the popup offers it (+10 coins); the ad only plays
/// if the player taps that button.
Future<void> showNotEnoughCoins(
  BuildContext context, {
  required String item,
  required int price,
}) async {
  final services = AppScope.of(context);
  final watch = await showDialog<bool>(
    context: context,
    builder: (_) => NotEnoughCoinsDialog(
      item: item,
      price: price,
      coins: services.wallet.coins,
      adReady: services.ads.rewardedReady,
    ),
  );
  if (watch != true || !context.mounted) return;
  final earned = await services.watchAdForCoins();
  if (!context.mounted) return;
  if (earned > 0) services.audio.purchase();
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          earned > 0
              ? '+$earned coins! Thanks for watching.'
              : 'No coins this time: the ad was closed early.',
        ),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
}

/// Pops `true` when the player chooses to watch an ad for coins.
class NotEnoughCoinsDialog extends StatelessWidget {
  const NotEnoughCoinsDialog({
    super.key,
    required this.item,
    required this.price,
    required this.coins,
    required this.adReady,
  });

  /// What the player tried to get, e.g. "A Bomb" or "Candy theme".
  final String item;
  final int price;
  final int coins;
  final ValueListenable<bool> adReady;

  @override
  Widget build(BuildContext context) {
    final missing = price - coins;
    return Dialog(
      key: const ValueKey('not-enough-coins'),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
        side: const BorderSide(color: GameColors.outlineNavy, width: 3),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CoinIcon(size: 64),
            const SizedBox(height: 10),
            const Text(
              'Not enough coins!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                fontFamily: AppFonts.display,
                color: GameColors.outlineNavy,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '$item costs $price coins.\n'
              'You have $coins, so you need $missing more.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                height: 1.35,
                fontWeight: FontWeight.w600,
                color: GameColors.outlineNavy,
              ),
            ),
            const SizedBox(height: 20),
            ValueListenableBuilder<bool>(
              valueListenable: adReady,
              builder: (context, ready, _) => ready
                  ? Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: JoyButton(
                        key: const ValueKey('not-enough-watch-ad'),
                        label: 'WATCH AD +${ShopCatalog.adRewardCoins}',
                        icon: Icons.ondemand_video_rounded,
                        color: GameColors.emerald,
                        height: 56,
                        fontSize: 18,
                        onPressed: () => Navigator.of(context).pop(true),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            JoyButton(
              key: const ValueKey('not-enough-ok'),
              label: 'OK',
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
