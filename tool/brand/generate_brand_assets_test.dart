// Generates the store and launcher artwork from the game's own widgets.
//
// Run from the project root:
//   flutter test tool/brand/generate_brand_assets_test.dart
//
// Writes:
//   store/app_icon_512.png              Play Store icon (512×512)
//   store/feature_graphic_1024x500.png  Play Store feature graphic
//   store/logo.png                      Logo, transparent background
//   store/logo_on_background.png        Logo on the brand gradient
//   android/app/src/main/res/mipmap-*/  Launcher icons (legacy + adaptive)
//
// It lives in tool/ (not test/), so `flutter test` doesn't run it.
//
// Google Play wants the feature graphic without an alpha channel; after
// generating, run:
//   convert store/feature_graphic_1024x500.png -background white \
//     -alpha remove -alpha off PNG24:store/feature_graphic_1024x500.png
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jewel_lines/app/theme/typography.dart';
import 'package:jewel_lines/app/widgets/game_logo.dart';
import 'package:material_ui/material_ui.dart';

import 'brand_art.dart';

Future<void> _loadFont(String family, String path) async {
  final bytes = File(path).readAsBytesSync();
  final loader = FontLoader(family)
    ..addFont(Future.value(ByteData.view(bytes.buffer)));
  await loader.load();
}

/// Renders [child] at [logical] size (or its natural size when `null`) and
/// saves it as a PNG of `size × pixelRatio` pixels (transparent where
/// nothing is drawn).
Future<void> _capture(
  WidgetTester tester,
  Widget child,
  Size? logical,
  String path, {
  double pixelRatio = 1,
}) async {
  final key = GlobalKey();
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Material(
        type: MaterialType.transparency,
        child: Align(
          alignment: Alignment.topLeft,
          child: RepaintBoundary(
            key: key,
            child: logical == null
                ? child
                : SizedBox.fromSize(size: logical, child: child),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: pixelRatio);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    File(path)
      ..createSync(recursive: true)
      ..writeAsBytesSync(data!.buffer.asUint8List());
  });
  // ignore: avoid_print
  print('wrote $path');
}

void main() {
  testWidgets('generate brand assets', (tester) async {
    await tester.runAsync(() async {
      await _loadFont(AppFonts.display, 'assets/fonts/Fredoka.ttf');
      await _loadFont(AppFonts.body, 'assets/fonts/Nunito.ttf');
    });
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(2200, 2200);
    addTearDown(tester.view.reset);

    // ---- Play Store ----
    await _capture(
      tester,
      const IconArt(),
      const Size.square(512),
      'store/app_icon_512.png',
    );
    await _capture(
      tester,
      const FeatureGraphic(),
      const Size(1024, 500),
      'store/feature_graphic_1024x500.png',
    );
    await _capture(
      tester,
      const Padding(padding: EdgeInsets.all(12), child: GameLogo(size: 120)),
      null,
      'store/logo.png',
      pixelRatio: 4,
    );
    await _capture(
      tester,
      const Stack(
        fit: StackFit.expand,
        children: [
          BrandBackground(),
          Center(
            child: Padding(
              padding: EdgeInsets.all(64),
              child: GameLogo(size: 120),
            ),
          ),
        ],
      ),
      const Size.square(1024),
      'store/logo_on_background.png',
    );

    // ---- Android launcher icons ----
    const densities = {
      'mdpi': 1.0,
      'hdpi': 1.5,
      'xhdpi': 2.0,
      'xxhdpi': 3.0,
      'xxxhdpi': 4.0,
    };
    const res = 'android/app/src/main/res';
    for (final MapEntry(key: name, value: scale) in densities.entries) {
      // Legacy icon (Android 7 and older): rounded square, 48 dp.
      await _capture(
        tester,
        ClipRRect(
          borderRadius: BorderRadius.circular(48 * 0.22),
          child: const IconArt(),
        ),
        const Size.square(48),
        '$res/mipmap-$name/ic_launcher.png',
        pixelRatio: scale,
      );
      // Adaptive icon layers (Android 8+): 108 dp, art inside the 66 dp
      // safe zone so every launcher mask shape keeps it whole.
      await _capture(
        tester,
        const IconLayer.background(),
        const Size.square(108),
        '$res/mipmap-$name/ic_launcher_background.png',
        pixelRatio: scale,
      );
      await _capture(
        tester,
        const IconLayer.foreground(),
        const Size.square(108),
        '$res/mipmap-$name/ic_launcher_foreground.png',
        pixelRatio: scale,
      );
    }
  });
}
