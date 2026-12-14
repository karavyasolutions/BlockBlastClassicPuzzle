import 'piece_shape.dart';

/// The 16 base shapes from the design document. Pieces never rotate or flip,
/// so each orientation that should appear in play is its own entry.
abstract final class PieceCatalogue {
  static final PieceShape domino = PieceShape.fromPattern(
    id: 'domino',
    name: 'Domino',
    sizeGroup: SizeGroup.small,
    pattern: ['##'],
  );

  static final PieceShape line3 = PieceShape.fromPattern(
    id: 'line3',
    name: 'Line of 3',
    sizeGroup: SizeGroup.small,
    pattern: ['###'],
  );

  static final PieceShape line4 = PieceShape.fromPattern(
    id: 'line4',
    name: 'Line of 4',
    sizeGroup: SizeGroup.medium,
    pattern: ['####'],
  );

  static final PieceShape line5 = PieceShape.fromPattern(
    id: 'line5',
    name: 'Line of 5',
    sizeGroup: SizeGroup.large,
    pattern: ['#####'],
  );

  static final PieceShape square = PieceShape.fromPattern(
    id: 'square',
    name: 'Square',
    sizeGroup: SizeGroup.medium,
    pattern: ['##', '##'],
  );

  static final PieceShape bigSquare = PieceShape.fromPattern(
    id: 'big_square',
    name: 'Big Square',
    sizeGroup: SizeGroup.large,
    pattern: ['###', '###', '###'],
  );

  static final PieceShape lPiece = PieceShape.fromPattern(
    id: 'l',
    name: 'L Piece',
    sizeGroup: SizeGroup.medium,
    pattern: ['#.', '#.', '##'],
  );

  static final PieceShape tPiece = PieceShape.fromPattern(
    id: 't',
    name: 'T Piece',
    sizeGroup: SizeGroup.medium,
    pattern: ['###', '.#.'],
  );

  static final PieceShape zigzag = PieceShape.fromPattern(
    id: 'zigzag',
    name: 'Zigzag',
    sizeGroup: SizeGroup.medium,
    pattern: ['##.', '.##'],
  );

  static final PieceShape sPiece = PieceShape.fromPattern(
    id: 's',
    name: 'S Piece',
    sizeGroup: SizeGroup.medium,
    pattern: ['.##', '##.'],
  );

  static final PieceShape corner = PieceShape.fromPattern(
    id: 'corner',
    name: 'Corner',
    sizeGroup: SizeGroup.small,
    pattern: ['##', '#.'],
  );

  static final PieceShape bigCorner = PieceShape.fromPattern(
    id: 'big_corner',
    name: 'Big Corner',
    sizeGroup: SizeGroup.large,
    pattern: ['###', '#..', '#..'],
  );

  static final PieceShape rectangle = PieceShape.fromPattern(
    id: 'rectangle',
    name: 'Rectangle',
    sizeGroup: SizeGroup.large,
    pattern: ['###', '###'],
  );

  // The source groups only list the horizontal small pieces; the vertical
  // variants are the same size, so they share the small group.
  static final PieceShape vLine3 = PieceShape.fromPattern(
    id: 'v_line3',
    name: 'Vertical Line of 3',
    sizeGroup: SizeGroup.small,
    pattern: ['#', '#', '#'],
  );

  static final PieceShape vDomino = PieceShape.fromPattern(
    id: 'v_domino',
    name: 'Vertical Domino',
    sizeGroup: SizeGroup.small,
    pattern: ['#', '#'],
  );

  static final PieceShape jPiece = PieceShape.fromPattern(
    id: 'j',
    name: 'J Piece',
    sizeGroup: SizeGroup.medium,
    pattern: ['.#', '.#', '##'],
  );

  static final List<PieceShape> all = List.unmodifiable([
    domino,
    line3,
    line4,
    line5,
    square,
    bigSquare,
    lPiece,
    tPiece,
    zigzag,
    sPiece,
    corner,
    bigCorner,
    rectangle,
    vLine3,
    vDomino,
    jPiece,
  ]);

  static final Map<String, PieceShape> _byId = {
    for (final shape in all) shape.id: shape,
  };

  /// Looks up a shape by its stable ID (e.g. when restoring a save).
  static PieceShape? byId(String id) => _byId[id];
}
