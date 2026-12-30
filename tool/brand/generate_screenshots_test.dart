// Renders Play Store phone screenshots (1080×1920) from the real screens,
// without ads or a status bar.
//
// Run from the project root:
//   flutter test --dart-define=STORE_SHOTS=true \
//     tool/brand/generate_screenshots_test.dart
// (the define hides the debug-only tools button)
//
// Writes store/screenshots/*.png (24-bit after removing the alpha channel:
// `mogrify -alpha off -define png:color-type=2 store/screenshots/*.png`).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jewel_lines/app/app.dart';
import 'package:jewel_lines/app/app_services.dart';
import 'package:jewel_lines/data/local/key_value_store.dart';
import 'package:jewel_lines/data/models/game_snapshot.dart';
import 'package:jewel_lines/data/repositories/game_repository.dart';
import 'package:jewel_lines/game/logic/scoring_service.dart';
import 'package:jewel_lines/game/models/board.dart';
import 'package:jewel_lines/game/models/game_mode.dart';
import 'package:jewel_lines/game/models/grid_point.dart';
import 'package:jewel_lines/game/models/jewel_color.dart';
import 'package:jewel_lines/game/models/piece.dart';
import 'package:jewel_lines/game/models/piece_catalogue.dart';
import 'package:jewel_lines/game/rendering/board_painter.dart';
import 'package:jewel_lines/game/widgets/game_board.dart';
import 'package:jewel_lines/game/widgets/piece_tray.dart';
import 'package:material_ui/material_ui.dart';

const _ratio = 2.625; // 1080×1920 px = 411×731 dp
final _boundary = GlobalKey();

/// Digits are [JewelColor] indexes, '.' is empty.
Board _board(List<String> rows) => Board.empty().withCells({
  for (var y = 0; y < rows.length; y++)
    for (var x = 0; x < rows[y].length; x++)
      if (rows[y][x] != '.')
        GridPoint(x, y): JewelColor.values[int.parse(rows[y][x])],
});

Piece _piece(int id, String shape, JewelColor color) =>
    Piece(id: id, shape: PieceCatalogue.byId(shape)!, color: color);

Future<void> _font(String family, String path) async {
  final bytes = File(path).readAsBytesSync();
  await (FontLoader(
    family,
  )..addFont(Future.value(ByteData.view(bytes.buffer)))).load();
}

Future<AppServices> _launch(
  WidgetTester tester, {
  Board? board,
  List<Piece?> tray = const [],
  int score = 0,
  int best = 2480,
  String theme = 'jewel',
  bool calm = true,
}) async {
  tester.view.devicePixelRatio = _ratio;
  tester.view.physicalSize = const Size(1080, 1920);
  // Room at the top, as on a phone with a status bar.
  tester.view.padding = const FakeViewPadding(top: 63);
  addTearDown(tester.view.reset);
  final store = InMemoryKeyValueStore()
    ..values['tutorial_seen'] = 1
    ..values['wallet.coins'] = 240
    ..values['wallet.welcome_given'] = 1
    ..values['wallet.themes'] = 'jewel,$theme'
    ..values['wallet.powerup.bomb'] = 2
    ..values['wallet.powerup.shuffle'] = 1;
  final games = GameRepository(store);
  await games.recordScore(GameMode.classic, best);
  if (board != null) {
    await games.saveActiveGame(
      GameSnapshot(
        mode: GameMode.classic,
        board: board,
        tray: tray,
        score: score,
        linesCleared: 12,
        combo: ComboState.none,
        nextPieceId: 10,
      ),
    );
  }
  final services = AppServices.withStore(store, reduceEffects: calm);
  services.settings.update((s) => s.copyWith(blockThemeId: theme));
  await tester.pumpWidget(
    RepaintBoundary(
      key: _boundary,
      child: PlocksyBlocksApp(
        loadServices: () async => services,
        splashMinDuration: Duration.zero,
      ),
    ),
  );
  await _wait(tester);
  return services;
}

/// Fixed-time pumping: some screens animate forever.
Future<void> _wait(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _tap(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(ValueKey(key)));
  await _wait(tester);
}

Future<void> _save(WidgetTester tester, String name) async {
  await tester.runAsync(() async {
    final object =
        _boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await object.toImage(pixelRatio: _ratio);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    File('store/screenshots/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(data!.buffer.asUint8List());
  });
}

void _shot(String name, Future<void> Function(WidgetTester) body) {
  testWidgets(name, (tester) async {
    debugDisableShadows = false; // tests draw shadows as solid boxes
    try {
      await body(tester);
      await _save(tester, name);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5)); // finish timers
    } finally {
      debugDisableShadows = true;
    }
  });
}

void main() {
  setUpAll(() async {
    await _font('Fredoka', 'assets/fonts/Fredoka.ttf');
    await _font('Nunito', 'assets/fonts/Nunito.ttf');
    final flutter = Platform.environment['FLUTTER_ROOT']!;
    await _font(
      'MaterialIcons',
      '$flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    );
  });

  _shot('1_home', (tester) async => _launch(tester));

  _shot('2_gameplay', (tester) async {
    await _launch(
      tester,
      score: 860,
      board: _board([
        '........',
        '.....6..',
        '....666.',
        '3.......',
        '33...22.',
        '43..1122',
        '444.1155',
        '4000.555',
      ]),
      tray: [
        _piece(1, 'line3', JewelColor.sapphire),
        _piece(2, 'square', JewelColor.ruby),
        _piece(3, 'v_line4', JewelColor.emerald),
      ],
    );
    await _tap(tester, 'play');
    await _tap(tester, 'continue-game');
  });

  _shot('3_line_clear', (tester) async {
    await _launch(
      tester,
      calm: false,
      score: 1240,
      board: _board([
        '........',
        '.66.....',
        '..66..5.',
        '......55',
        '2......5',
        '22.33...',
        '111..444',
        '000..522',
      ]),
      tray: [
        _piece(1, 'square', JewelColor.topaz),
        _piece(2, 'line4', JewelColor.aqua),
        _piece(3, 'domino', JewelColor.ruby),
      ],
    );
    await _tap(tester, 'play');
    await _tap(tester, 'continue-game');

    // Drop the square into the gap: two rows clear at once.
    final tray = tester.getRect(find.byType(PieceTray));
    final start = Offset(tray.left + tray.width / 6, tray.center.dy);
    final box = tester.getRect(
      find
          .descendant(
            of: find.byType(GameBoard),
            matching: find.byType(CustomPaint),
          )
          .first,
    );
    final grid = BoardPainter.gridRect(box.size).shift(box.topLeft);
    final cell = grid.width / 8;
    final target = Offset(
      grid.left + 4 * cell,
      grid.top + 8 * cell + 96, // the lifted piece sits 96 above the finger
    );
    final gesture = await tester.startGesture(start);
    await gesture.moveTo(Offset.lerp(start, target, 0.5)!);
    await gesture.moveTo(target);
    await tester.pump();
    await gesture.up();
    for (var i = 0; i < 28; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  });

  _shot('4_ocean_theme', (tester) async {
    await _launch(
      tester,
      theme: 'ocean',
      score: 1530,
      board: _board([
        '11......',
        '1.......',
        '...5....',
        '..555...',
        '......66',
        '22.33.66',
        '2233.044',
        '.500044.',
      ]),
      tray: [
        _piece(1, 'v_line3', JewelColor.ruby),
        _piece(2, 'line4', JewelColor.topaz),
        _piece(3, 'square', JewelColor.amethyst),
      ],
    );
    await _tap(tester, 'play');
    await _tap(tester, 'continue-game');
  });

  _shot('5_themes_shop', (tester) async {
    await _launch(tester, theme: 'candy');
    await _tap(tester, 'shop');
  });
}
