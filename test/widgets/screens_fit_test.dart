import 'package:flutter_test/flutter_test.dart';
import 'package:jewel_lines/app/app.dart';
import 'package:jewel_lines/app/app_services.dart';
import 'package:jewel_lines/core/ads/ad_service.dart';
import 'package:jewel_lines/data/local/key_value_store.dart';
import 'package:jewel_lines/data/models/game_snapshot.dart';
import 'package:jewel_lines/data/repositories/game_repository.dart';
import 'package:jewel_lines/game/logic/scoring_service.dart';
import 'package:jewel_lines/game/models/game_mode.dart';
import 'package:jewel_lines/game/models/jewel_color.dart';
import 'package:jewel_lines/game/models/piece.dart';
import 'package:jewel_lines/game/models/piece_catalogue.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/boards.dart';

/// Walks every Phase 5 screen on a small phone and with large text and
/// fails on any overflow/layout error.
void main() {
  const configs = [
    (Size(320, 568), 1.0),
    (Size(393, 852), 1.3),
    (Size(800, 1280), 1.0),
  ];

  for (final (size, textScale) in configs) {
    testWidgets('all screens fit at $size, text ×$textScale', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final store = InMemoryKeyValueStore();
      await GameRepository(store).saveActiveGame(
        GameSnapshot(
          mode: GameMode.classic,
          board: onlyDominoFits(),
          tray: [
            Piece(id: 1, shape: PieceCatalogue.domino, color: JewelColor.ruby),
            Piece(id: 2, shape: PieceCatalogue.line5, color: JewelColor.aqua),
            Piece(
              id: 3,
              shape: PieceCatalogue.bigSquare,
              color: JewelColor.topaz,
            ),
          ],
          score: 650,
          linesCleared: 3,
          combo: ComboState.none,
          nextPieceId: 4,
        ),
      );

      Future<void> step(String key) async {
        await tester.tap(find.byKey(ValueKey(key)));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'after $key');
      }

      await tester.pumpWidget(
        PlocksyBlocksApp(
          loadServices: () async => AppServices.withStore(
            store,
            reduceEffects: true,
            // Real banners are ~50–90 px; check screens still fit.
            ads: FakeAdService(bannerHeight: 90),
          ),
          splashMinDuration: Duration.zero,
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'splash');
      await tester.pump();
      await tester.pumpAndSettle();

      // First launch: tutorial pages.
      expect(tester.takeException(), isNull, reason: 'tutorial 1');
      await step('tutorial-next');
      await step('tutorial-next');
      await step('tutorial-next'); // → Home + saved game (continue flow)

      // The saved game is restored directly by "Got it!".
      await step('pause-button');
      await step('restart'); // confirmation dialog (score 650)
      await step('keep-playing');
      await step('home');
      await step('shop');
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      await step('settings');
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      await step('play'); // Continue dialog
      await step('continue-game');
      expect(tester.takeException(), isNull, reason: 'gameplay');
    });
  }
}
