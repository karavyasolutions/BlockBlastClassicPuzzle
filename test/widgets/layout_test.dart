import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:jewel_lines/app/theme/app_theme.dart';
import 'package:jewel_lines/features/debug/shape_gallery_screen.dart';
import 'package:jewel_lines/features/gameplay/gameplay_screen.dart';
import 'package:jewel_lines/game/models/jewel_color.dart';
import 'package:jewel_lines/game/models/piece.dart';
import 'package:jewel_lines/game/models/piece_catalogue.dart';
import 'package:jewel_lines/game/rendering/board_painter.dart';
import 'package:jewel_lines/game/widgets/game_board.dart';
import 'package:jewel_lines/game/widgets/piece_tray.dart';
import 'package:jewel_lines/game/widgets/piece_view.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _pumpAt(WidgetTester tester, Size logicalSize, Widget home) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = logicalSize;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(theme: AppTheme.light(), home: home));
}

void main() {
  // Small phone, typical phone, tall phone, small tablet (portrait).
  const sizes = [
    Size(320, 568),
    Size(393, 852),
    Size(360, 800),
    Size(800, 1280),
  ];

  for (final size in sizes) {
    testWidgets('gameplay layout fits at ${size.width}×${size.height}', (
      tester,
    ) async {
      await _pumpAt(tester, size, GameplayScreen(random: Random(1)));

      expect(tester.takeException(), isNull); // no overflow errors

      final boardPaint = find.descendant(
        of: find.byType(GameBoard),
        matching: find.byType(CustomPaint),
      );
      final boardRect = tester.getRect(boardPaint.first);
      expect(boardRect.width, closeTo(boardRect.height, 0.01));
      expect(boardRect.width, greaterThan(size.width * 0.6));
      expect(boardRect.left, greaterThanOrEqualTo(0));
      expect(boardRect.right, lessThanOrEqualTo(size.width));

      final trayRect = tester.getRect(find.byType(PieceTray));
      expect(trayRect.top, greaterThanOrEqualTo(boardRect.bottom));
      expect(trayRect.bottom, lessThanOrEqualTo(size.height));

      final pieces = find.byType(PieceView);
      expect(pieces, findsNWidgets(3));
      for (final element in pieces.evaluate()) {
        final r = tester.getRect(find.byWidget(element.widget));
        expect(trayRect.contains(r.topLeft), isTrue);
        expect(
          trayRect.contains(r.bottomRight - const Offset(0.01, 0.01)),
          isTrue,
        );
      }
    });
  }

  testWidgets('tray fits the widest and tallest shapes in every slot', (
    tester,
  ) async {
    final pieces = [
      Piece(id: 1, shape: PieceCatalogue.line5, color: JewelColor.ruby),
      Piece(id: 2, shape: PieceCatalogue.bigSquare, color: JewelColor.aqua),
      Piece(id: 3, shape: PieceCatalogue.vLine3, color: JewelColor.topaz),
    ];
    await _pumpAt(
      tester,
      const Size(320, 568),
      Center(
        child: SizedBox(
          width: 300,
          height: 100,
          child: PieceTray(pieces: pieces, maxCellSize: 40),
        ),
      ),
    );
    final trayRect = tester.getRect(find.byType(PieceTray));
    final views = tester.widgetList<PieceView>(find.byType(PieceView)).toList();
    expect(views, hasLength(3));
    for (final v in views) {
      final r = tester.getRect(find.byWidget(v));
      expect(r.width, closeTo(v.piece.shape.width * v.cellSize, 0.01));
      expect(r.height, closeTo(v.piece.shape.height * v.cellSize, 0.01));
      expect(r.width, lessThanOrEqualTo(trayRect.width / 3));
      expect(r.height, lessThanOrEqualTo(trayRect.height));
    }
  });

  testWidgets('used tray slots render as empty', (tester) async {
    await _pumpAt(
      tester,
      const Size(393, 852),
      SizedBox(
        height: 150,
        child: PieceTray(
          pieces: [
            null,
            Piece(id: 1, shape: PieceCatalogue.tPiece, color: JewelColor.ruby),
            null,
          ],
          maxCellSize: 30,
        ),
      ),
    );
    expect(find.byType(PieceView), findsOneWidget);
  });

  test('board grid rect is square and inset by the frame padding', () {
    final grid = BoardPainter.gridRect(const Size.square(400));
    expect(grid.width, grid.height);
    expect(grid.left, closeTo(400 * BoardPainter.paddingFraction, 1e-9));
  });

  testWidgets('shape gallery renders every catalogue shape', (tester) async {
    await _pumpAt(tester, const Size(800, 2400), const ShapeGalleryScreen());
    expect(tester.takeException(), isNull);
    expect(find.byType(PieceView), findsNWidgets(PieceCatalogue.all.length));
  });
}
