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
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jewel_lines/app/theme/game_colors.dart';
import 'package:jewel_lines/app/theme/typography.dart';
import 'package:jewel_lines/app/widgets/block_buddy.dart';
import 'package:jewel_lines/app/widgets/game_logo.dart';
import 'package:jewel_lines/game/models/board.dart';
import 'package:jewel_lines/game/models/grid_point.dart';
import 'package:jewel_lines/game/models/jewel_color.dart';
import 'package:jewel_lines/game/models/piece.dart';
import 'package:jewel_lines/game/models/piece_catalogue.dart';
import 'package:jewel_lines/game/rendering/block_painting.dart';
import 'package:jewel_lines/game/widgets/game_board.dart';
import 'package:jewel_lines/game/widgets/piece_view.dart';
import 'package:material_ui/material_ui.dart';

const brandTop = Color(0xFF5B6CFF); // = native launch colour
const brandBottom = Color(0xFF9A5CF5);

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
      const DecoratedBox(
        decoration: BoxDecoration(gradient: _brandGradient),
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(64),
            child: GameLogo(size: 120),
          ),
        ),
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
        const IconArt(foreground: false),
        const Size.square(108),
        '$res/mipmap-$name/ic_launcher_background.png',
        pixelRatio: scale,
      );
      await _capture(
        tester,
        const IconArt(background: false, contentScale: 0.6),
        const Size.square(108),
        '$res/mipmap-$name/ic_launcher_foreground.png',
        pixelRatio: scale,
      );
    }
  });
}

const _brandGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [brandTop, brandBottom],
);

/// One jewel block, as drawn in the game.
class _Block extends StatelessWidget {
  const _Block(this.color, {this.angle = 0});

  final Color color;
  final double angle;

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: angle,
    child: CustomPaint(painter: _BlockPainter(color), size: Size.infinite),
  );
}

class _BlockPainter extends CustomPainter {
  _BlockPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) =>
      BlockPainting.paintBlock(canvas, Offset.zero & size, color);

  @override
  bool shouldRepaint(_BlockPainter old) => old.color != color;
}

/// Faint rounded squares scattered on the brand gradient.
class _Confetti extends StatelessWidget {
  const _Confetti({this.seed = 3, this.count = 14});

  final int seed;
  final int count;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _ConfettiPainter(seed, count), size: Size.infinite);
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.seed, this.count);

  final int seed;
  final int count;

  @override
  void paint(Canvas canvas, Size size) {
    final r = math.Random(seed);
    final side = size.shortestSide;
    for (var i = 0; i < count; i++) {
      final s = side * (0.05 + r.nextDouble() * 0.07);
      final c = Offset(
        r.nextDouble() * size.width,
        r.nextDouble() * size.height,
      );
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate((r.nextDouble() - 0.5) * 0.8);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: s, height: s),
          Radius.circular(s * 0.25),
        ),
        Paint()..color = Colors.white.withValues(alpha: 0.10),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => false;
}

/// The app icon: smiling block buddy with jewel blocks on the brand
/// gradient. Layers can be drawn separately for Android adaptive icons.
class IconArt extends StatelessWidget {
  const IconArt({
    super.key,
    this.background = true,
    this.foreground = true,
    this.contentScale = 0.92,
  });

  final bool background;
  final bool foreground;

  /// Size of the artwork relative to the icon.
  final double contentScale;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final s = box.biggest.shortestSide;
        final u = s * contentScale;
        return Stack(
          fit: StackFit.expand,
          children: [
            if (background) ...[
              const DecoratedBox(
                decoration: BoxDecoration(gradient: _brandGradient),
              ),
              const _Confetti(seed: 11, count: 9),
            ],
            if (foreground)
              Center(
                child: SizedBox.square(
                  dimension: u,
                  child: Stack(
                    children: [
                      Positioned(
                        left: u * 0.02,
                        top: u * 0.06,
                        width: u * 0.3,
                        height: u * 0.3,
                        child: const _Block(GameColors.ruby, angle: -0.2),
                      ),
                      Positioned(
                        right: u * 0.04,
                        top: u * 0.03,
                        width: u * 0.24,
                        height: u * 0.24,
                        child: const _Block(GameColors.sapphire, angle: 0.18),
                      ),
                      Positioned(
                        left: u * 0.05,
                        bottom: u * 0.07,
                        width: u * 0.22,
                        height: u * 0.22,
                        child: const _Block(GameColors.emerald, angle: 0.14),
                      ),
                      Align(
                        alignment: const Alignment(0.18, 0.22),
                        child: BlockBuddy(
                          size: u * 0.6,
                          mood: BuddyMood.excited,
                          animate: false,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Play Store feature graphic (1024×500): logo and tagline on the left,
/// a mini board with the buddy and pieces on the right.
class FeatureGraphic extends StatelessWidget {
  const FeatureGraphic({super.key});

  static final _board = () {
    const rows = ['..1..', '.22..', '.2333', '44.5.', '44655'];
    final cells = <GridPoint, JewelColor?>{};
    for (var y = 0; y < rows.length; y++) {
      for (var x = 0; x < rows[y].length; x++) {
        final ch = rows[y][x];
        if (ch != '.') {
          cells[GridPoint(x, y)] = JewelColor.values[int.parse(ch) % 7];
        }
      }
    }
    return Board.empty(width: 5, height: 5).withCells(cells);
  }();

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(decoration: BoxDecoration(gradient: _brandGradient)),
        const _Confetti(seed: 5, count: 18),
        // Left: logo + tagline.
        const Positioned(
          left: 48,
          top: 0,
          bottom: 0,
          width: 470,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              GameLogo(size: 92),
              SizedBox(height: 22),
              Text(
                'Drag, drop & blast the lines!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: AppFonts.display,
                  fontWeight: FontWeight.w700,
                  fontSize: 30,
                  color: Colors.white,
                  shadows: [
                    Shadow(color: Color(0x66000000), offset: Offset(0, 3)),
                  ],
                ),
              ),
            ],
          ),
        ),
        // Right: tilted mini board.
        Positioned(
          left: 600,
          top: 92,
          width: 300,
          height: 300,
          child: Transform.rotate(
            angle: -0.08,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x55000000),
                    blurRadius: 24,
                    offset: Offset(0, 10),
                  ),
                ],
              ),
              child: GameBoard(board: _board),
            ),
          ),
        ),
        // Floating pieces.
        Positioned(
          left: 912,
          top: 64,
          child: Transform.rotate(
            angle: 0.25,
            child: PieceView(
              piece: Piece(
                id: 0,
                shape: PieceCatalogue.tPiece,
                color: JewelColor.amethyst,
              ),
              cellSize: 26,
            ),
          ),
        ),
        Positioned(
          left: 940,
          top: 300,
          child: Transform.rotate(
            angle: -0.2,
            child: PieceView(
              piece: Piece(
                id: 1,
                shape: PieceCatalogue.lPiece,
                color: JewelColor.topaz,
              ),
              cellSize: 26,
            ),
          ),
        ),
        // Buddy peeking over the board's corner.
        const Positioned(
          left: 540,
          top: 310,
          child: BlockBuddy(size: 150, mood: BuddyMood.excited, animate: false),
        ),
      ],
    );
  }
}
