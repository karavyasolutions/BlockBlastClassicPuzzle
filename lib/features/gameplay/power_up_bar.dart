import 'package:material_ui/material_ui.dart';

import '../../app/theme/game_colors.dart';
import '../../app/theme/typography.dart';
import '../../game/models/power_up.dart';
import '../shop/power_up_icon.dart';

/// State of one power-up button in the game.
class PowerUpSlot {
  const PowerUpSlot({
    required this.powerUp,
    required this.stock,
    required this.used,
    this.armed = false,
  });

  final PowerUp powerUp;

  /// How many the player owns.
  final int stock;

  /// Already used in this game (once per game).
  final bool used;

  /// Bomb waiting for the player to tap the board.
  final bool armed;
}

/// Small row of power-up buttons between the board and the tray.
class PowerUpBar extends StatelessWidget {
  const PowerUpBar({super.key, required this.slots, required this.onTap});

  final List<PowerUpSlot> slots;
  final ValueChanged<PowerUp> onTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (final (i, slot) in slots.indexed) ...[
          if (i > 0) const SizedBox(width: 28),
          _PowerUpButton(slot: slot, onTap: () => onTap(slot.powerUp)),
        ],
      ],
    );
  }
}

class _PowerUpButton extends StatelessWidget {
  const _PowerUpButton({required this.slot, required this.onTap});

  final PowerUpSlot slot;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = slot.powerUp;
    final String badge;
    final String state;
    if (slot.used) {
      badge = '✓';
      state = 'used this game';
    } else if (slot.stock == 0) {
      badge = '+';
      state = 'none left, tap to buy';
    } else {
      badge = '${slot.stock}';
      state = slot.armed ? 'ready, tap the board' : '${slot.stock} left';
    }
    return Semantics(
      button: true,
      label: '${p.label}, $state',
      excludeSemantics: true,
      child: GestureDetector(
        key: ValueKey('powerup-${p.id}'),
        onTap: onTap,
        child: AnimatedScale(
          scale: slot.armed ? 1.15 : 1,
          duration: const Duration(milliseconds: 150),
          child: Opacity(
            opacity: slot.used ? 0.45 : 1,
            child: SizedBox(
              width: 54,
              height: 50,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: 0,
                    top: 2,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: slot.armed
                            ? const [
                                BoxShadow(
                                  color: GameColors.topaz,
                                  blurRadius: 14,
                                  spreadRadius: 4,
                                ),
                              ]
                            : null,
                      ),
                      child: PowerUpIcon(powerUp: p, size: 46),
                    ),
                  ),
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Container(
                      constraints: const BoxConstraints(minWidth: 22),
                      height: 22,
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      decoration: BoxDecoration(
                        color: slot.stock == 0 && !slot.used
                            ? GameColors.emerald
                            : Colors.white,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: GameColors.outlineNavy,
                          width: 2,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        badge,
                        style: TextStyle(
                          fontFamily: AppFonts.display,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                          height: 1,
                          color: slot.stock == 0 && !slot.used
                              ? Colors.white
                              : GameColors.outlineNavy,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
