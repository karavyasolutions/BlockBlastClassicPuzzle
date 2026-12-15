import 'package:flutter_test/flutter_test.dart';
import 'package:jewel_lines/app/app.dart';
import 'package:jewel_lines/app/app_services.dart';
import 'package:jewel_lines/core/audio/sound_backend.dart';
import 'package:jewel_lines/core/haptics/game_haptics.dart';
import 'package:jewel_lines/data/local/key_value_store.dart';
import 'package:jewel_lines/data/models/game_snapshot.dart';
import 'package:jewel_lines/data/repositories/game_repository.dart';
import 'package:jewel_lines/data/repositories/settings_repository.dart';
import 'package:jewel_lines/features/gameplay/gameplay_screen.dart';
import 'package:jewel_lines/features/home/home_screen.dart';
import 'package:jewel_lines/features/how_to_play/how_to_play_screen.dart';
import 'package:jewel_lines/features/settings/settings_screen.dart';
import 'package:jewel_lines/game/controllers/drag_controller.dart';
import 'package:jewel_lines/game/logic/scoring_service.dart';
import 'package:jewel_lines/game/models/board.dart';
import 'package:jewel_lines/game/models/game_mode.dart';
import 'package:jewel_lines/game/models/jewel_color.dart';
import 'package:jewel_lines/game/models/piece.dart';
import 'package:jewel_lines/game/models/piece_catalogue.dart';
import 'package:jewel_lines/game/rendering/board_painter.dart';
import 'package:jewel_lines/game/rendering/ghost_painter.dart';
import 'package:jewel_lines/game/widgets/game_board.dart';
import 'package:jewel_lines/game/widgets/piece_tray.dart';
import 'package:jewel_lines/features/shop/shop_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../helpers/boards.dart';

Piece p(int id, String shape) =>
    Piece(id: id, shape: PieceCatalogue.byId(shape)!, color: JewelColor.ruby);

class Harness {
  Harness() : store = InMemoryKeyValueStore()..values['tutorial_seen'] = 1;

  final InMemoryKeyValueStore store;
  final sound = RecordingSoundBackend();
  final haptics = <HapticKind>[];
  late AppServices services;

  SettingsRepository get settings => services.settings;

  Future<void> launch(WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      BlockBlastApp(
        loadServices: () async {
          services = AppServices.withStore(
            store,
            sound: sound,
            haptics: (k) async => haptics.add(k),
            reduceEffects: true,
          );
          await services.audio.init();
          return services;
        },
        splashMinDuration: Duration.zero,
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.pumpAndSettle();
  }

  /// Sets the coin balance (welcome gift already given).
  void giveCoins(int coins) {
    store.values['wallet.coins'] = coins;
    store.values['wallet.welcome_given'] = 1;
  }

  Future<void> saveGame({Board? board, List<Piece?>? tray, int score = 0}) =>
      GameRepository(store).saveActiveGame(
        GameSnapshot(
          mode: GameMode.classic,
          board: board ?? Board.empty(),
          tray: tray ?? [p(1, 'square'), p(2, 'line3'), p(3, 't')],
          score: score,
          linesCleared: 0,
          combo: ComboState.none,
          nextPieceId: 4,
        ),
      );
}

Future<void> tapKey(WidgetTester tester, String key) async {
  await tester.ensureVisible(find.byKey(ValueKey(key)));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(ValueKey(key)));
  await tester.pumpAndSettle();
}

Rect gridRect(WidgetTester tester) {
  final r = tester.getRect(
    find
        .descendant(
          of: find.byType(GameBoard),
          matching: find.byType(CustomPaint),
        )
        .first,
  );
  return BoardPainter.gridRect(r.size).shift(r.topLeft);
}

Offset slot(WidgetTester tester, int i) {
  final t = tester.getRect(find.byType(PieceTray));
  return Offset(t.left + t.width * (i + 0.5) / 3, t.center.dy);
}

Offset finger(WidgetTester tester, Piece piece, int x, int y, PieceLift lift) {
  final g = gridRect(tester);
  final cell = g.width / 8;
  return Offset(
    g.left + x * cell + piece.shape.width * cell / 2,
    g.top + y * cell + piece.shape.height * cell + lift.offset,
  );
}

void main() {
  setUp(() {
    PackageInfo.setMockInitialValues(
      appName: 'Block Blast Classic Puzzle',
      packageName: 'test',
      version: '0.1.0',
      buildNumber: '1',
      buildSignature: '',
    );
  });

  testWidgets('Settings opens from Home; toggles save and apply instantly', (
    tester,
  ) async {
    final h = Harness()..giveCoins(500);
    await h.launch(tester);
    await tapKey(tester, 'settings');
    expect(find.byType(SettingsScreen), findsOneWidget);

    await tapKey(tester, 'setting-sound');
    expect(h.settings.value.soundEffects, isFalse);
    expect(h.store.values['settings.soundEffects'], 0);

    await tapKey(tester, 'setting-music');
    expect(h.settings.value.music, isFalse);
    expect(h.sound.musicEvents.last, 'pause'); // stopped immediately

    await tapKey(tester, 'setting-vibration');
    await tapKey(tester, 'setting-preview');
    await tapKey(tester, 'lift-high');
    await tapKey(tester, 'setting-colorblind');
    expect(h.settings.value.vibration, isFalse);
    expect(h.settings.value.showDropPreview, isFalse);
    expect(h.settings.value.pieceLift, PieceLift.high);
    expect(h.settings.value.colorBlindSymbols, isTrue);

    // Candy is locked: tapping it opens the Shop, where it can be bought.
    expect(find.byKey(const ValueKey('theme-lock-candy')), findsOneWidget);
    await tapKey(tester, 'theme-candy');
    expect(find.byType(ShopScreen), findsOneWidget);
    expect(h.settings.value.blockThemeId, 'jewel');
    await tapKey(tester, 'shop-theme-candy');
    await tapKey(tester, 'confirm-buy');
    expect(h.services.wallet.coins, 500 - 150);
    expect(h.settings.value.blockThemeId, 'candy'); // equipped after buying
    expect(h.store.values['settings.blockTheme'], 'candy');
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('theme-lock-candy')), findsNothing);

    // Owned themes switch directly in Settings.
    await tapKey(tester, 'theme-jewel');
    expect(h.settings.value.blockThemeId, 'jewel');
    await tapKey(tester, 'theme-candy');
    expect(h.settings.value.blockThemeId, 'candy');

    // Survives a "restart".
    final reloaded = SettingsRepository(h.store).value;
    expect(reloaded, h.settings.value);

    // App version (bottom of the list, built lazily).
    await tester.scrollUntilVisible(
      find.text('0.1.0 (1)'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('0.1.0 (1)'), findsOneWidget);

    // How to Play opens from Settings.
    await tapKey(tester, 'setting-how-to-play');
    expect(find.byType(HowToPlayScreen), findsOneWidget);
  });

  testWidgets('theme and colour-blind symbols reach the game board', (
    tester,
  ) async {
    final h = Harness();
    h.store.values['wallet.themes'] = 'wood'; // bought earlier
    await h.saveGame(score: 5);
    await h.launch(tester);
    await h.settings.update(
      (s) => s.copyWith(blockThemeId: 'wood', colorBlindSymbols: true),
    );
    await tester.pumpAndSettle();
    await tapKey(tester, 'play');
    await tapKey(tester, 'continue-game');
    final painter = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((c) => c.painter)
        .whereType<BoardPainter>()
        .single;
    expect(painter.palette.id, 'wood');
    expect(painter.palette.showSymbols, isTrue);
  });

  testWidgets('piece lift and drop preview settings change gameplay', (
    tester,
  ) async {
    final h = Harness();
    await h.saveGame(score: 5);
    await h.launch(tester);
    await h.settings.update(
      (s) => s.copyWith(pieceLift: PieceLift.high, showDropPreview: false),
    );
    await tester.pumpAndSettle();
    await tapKey(tester, 'play');
    await tapKey(tester, 'continue-game');

    final screen = tester.widget<GameplayScreen>(find.byType(GameplayScreen));
    expect(screen.lift, PieceLift.high);
    expect(screen.showDropPreview, isFalse);

    // Drop with the high-lift geometry lands exactly on the target cell.
    final g = await tester.startGesture(slot(tester, 0));
    await tester.pump();
    await g.moveTo(finger(tester, p(1, 'square'), 3, 3, PieceLift.high));
    await tester.pump();
    final ghosts = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((c) => c.painter)
        .whereType<GhostPainter>();
    expect(ghosts, isEmpty); // preview turned off
    await g.up();
    await tester.pumpAndSettle();
    final board = tester.widget<GameBoard>(find.byType(GameBoard)).board;
    expect(board.isOccupied(3, 3) && board.isOccupied(4, 4), isTrue);
  });

  testWidgets('gameplay plays sounds and haptics for real actions', (
    tester,
  ) async {
    final h = Harness();
    await h.saveGame(
      board: onlyDominoFits(),
      tray: [p(1, 'domino'), p(2, 'line5'), p(3, 'big_square')],
      score: 3,
    );
    await h.launch(tester);
    await tapKey(tester, 'play');
    await tapKey(tester, 'continue-game');
    h.sound.played.clear();
    h.haptics.clear();

    // Invalid drop over the board: the line5 doesn't fit.
    var g = await tester.startGesture(slot(tester, 1));
    await tester.pump();
    await g.moveTo(finger(tester, p(2, 'line5'), 0, 0, PieceLift.medium));
    await tester.pump();
    await g.up();
    await tester.pumpAndSettle();
    expect(h.sound.played, ['pop.wav', 'invalid.wav']);
    expect(h.haptics, [HapticKind.tick]);

    // Valid placement that ends the game.
    h.sound.played.clear();
    g = await tester.startGesture(slot(tester, 0));
    await tester.pump();
    await g.moveTo(finger(tester, p(1, 'domino'), 0, 0, PieceLift.medium));
    await tester.pump();
    await g.up();
    await tester.pumpAndSettle();
    expect(h.sound.played, ['pop.wav', 'place_small.wav', 'game_over.wav']);
    expect(h.haptics.last, HapticKind.light);
  });

  testWidgets('pausing ducks the music', (tester) async {
    final h = Harness();
    await h.saveGame(score: 5);
    await h.launch(tester);
    await tapKey(tester, 'play');
    await tapKey(tester, 'continue-game');
    await tapKey(tester, 'pause-button');
    expect(h.sound.musicVolume, closeTo(0.12, 1e-9));
    await tapKey(tester, 'resume');
    expect(h.sound.musicVolume, closeTo(0.45, 1e-9));
  });

  testWidgets('buttons make a soft tap sound', (tester) async {
    final h = Harness();
    await h.launch(tester);
    h.sound.played.clear();
    await tapKey(tester, 'modes');
    expect(h.sound.played, ['tap.wav']);
    expect(find.byType(HomeScreen, skipOffstage: false), findsOneWidget);
  });
}
