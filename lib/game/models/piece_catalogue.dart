import 'piece_shape.dart';

/// Every shape that can appear in the tray.
///
/// Pieces never rotate or flip, so each direction that should appear in play
/// is its own entry. Directions of the same piece share a [PieceShape.family]
/// so the generator treats them as one piece (see `PieceGenerator`).
///
/// IDs are persisted in save files: never rename an existing ID.
abstract final class PieceCatalogue {
  static PieceShape _shape(
    String id,
    String name,
    SizeGroup group,
    List<String> pattern, {
    String? family,
  }) => PieceShape.fromPattern(
    id: id,
    name: name,
    sizeGroup: group,
    pattern: pattern,
    family: family,
  );

  // ── Single box ────────────────────────────────────────────────────────
  static final PieceShape single = _shape(
    'single',
    'Single Box',
    SizeGroup.small,
    ['#'],
  );

  // ── Straight lines ────────────────────────────────────────────────────
  static final PieceShape domino = _shape('domino', 'Domino', SizeGroup.small, [
    '##',
  ]);
  static final PieceShape vDomino = _shape(
    'v_domino',
    'Vertical Domino',
    SizeGroup.small,
    ['#', '#'],
    family: 'domino',
  );

  static final PieceShape line3 = _shape(
    'line3',
    'Line of 3',
    SizeGroup.small,
    ['###'],
  );
  static final PieceShape vLine3 = _shape(
    'v_line3',
    'Vertical Line of 3',
    SizeGroup.small,
    ['#', '#', '#'],
    family: 'line3',
  );

  static final PieceShape line4 = _shape(
    'line4',
    'Line of 4',
    SizeGroup.medium,
    ['####'],
  );
  static final PieceShape vLine4 = _shape(
    'v_line4',
    'Vertical Line of 4',
    SizeGroup.medium,
    ['#', '#', '#', '#'],
    family: 'line4',
  );

  static final PieceShape line5 = _shape(
    'line5',
    'Line of 5',
    SizeGroup.large,
    ['#####'],
  );
  static final PieceShape vLine5 = _shape(
    'v_line5',
    'Vertical Line of 5',
    SizeGroup.large,
    ['#', '#', '#', '#', '#'],
    family: 'line5',
  );

  // ── Squares and rectangles ────────────────────────────────────────────
  static final PieceShape square = _shape(
    'square',
    'Square',
    SizeGroup.medium,
    ['##', '##'],
  );

  static final PieceShape bigSquare = _shape(
    'big_square',
    'Big Square',
    SizeGroup.large,
    ['###', '###', '###'],
  );

  static final PieceShape rectangle = _shape(
    'rectangle',
    'Rectangle',
    SizeGroup.large,
    ['###', '###'],
  );
  static final PieceShape vRectangle = _shape(
    'v_rectangle',
    'Tall Rectangle',
    SizeGroup.large,
    ['##', '##', '##'],
    family: 'rectangle',
  );

  // ── Small corner (3 blocks) ───────────────────────────────────────────
  static final PieceShape corner = _shape('corner', 'Corner', SizeGroup.small, [
    '##',
    '#.',
  ]);
  static final PieceShape cornerTopRight = _shape(
    'corner_tr',
    'Corner (top right)',
    SizeGroup.small,
    ['##', '.#'],
    family: 'corner',
  );
  static final PieceShape cornerBottomLeft = _shape(
    'corner_bl',
    'Corner (bottom left)',
    SizeGroup.small,
    ['#.', '##'],
    family: 'corner',
  );
  static final PieceShape cornerBottomRight = _shape(
    'corner_br',
    'Corner (bottom right)',
    SizeGroup.small,
    ['.#', '##'],
    family: 'corner',
  );

  // ── Big corner (5 blocks) ─────────────────────────────────────────────
  static final PieceShape bigCorner = _shape(
    'big_corner',
    'Big Corner',
    SizeGroup.large,
    ['###', '#..', '#..'],
  );
  static final PieceShape bigCornerTopRight = _shape(
    'big_corner_tr',
    'Big Corner (top right)',
    SizeGroup.large,
    ['###', '..#', '..#'],
    family: 'big_corner',
  );
  static final PieceShape bigCornerBottomLeft = _shape(
    'big_corner_bl',
    'Big Corner (bottom left)',
    SizeGroup.large,
    ['#..', '#..', '###'],
    family: 'big_corner',
  );
  static final PieceShape bigCornerBottomRight = _shape(
    'big_corner_br',
    'Big Corner (bottom right)',
    SizeGroup.large,
    ['..#', '..#', '###'],
    family: 'big_corner',
  );

  // ── L piece (4 directions) ────────────────────────────────────────────
  static final PieceShape lPiece = _shape('l', 'L Piece', SizeGroup.medium, [
    '#.',
    '#.',
    '##',
  ]);
  static final PieceShape lFlat = _shape(
    'l_flat',
    'L Piece (lying)',
    SizeGroup.medium,
    ['###', '#..'],
    family: 'l',
  );
  static final PieceShape lUpsideDown = _shape(
    'l_down',
    'L Piece (upside down)',
    SizeGroup.medium,
    ['##', '.#', '.#'],
    family: 'l',
  );
  static final PieceShape lFlatUp = _shape(
    'l_flat_up',
    'L Piece (lying, up)',
    SizeGroup.medium,
    ['..#', '###'],
    family: 'l',
  );

  // ── J piece (4 directions) ────────────────────────────────────────────
  static final PieceShape jPiece = _shape('j', 'J Piece', SizeGroup.medium, [
    '.#',
    '.#',
    '##',
  ]);
  static final PieceShape jFlat = _shape(
    'j_flat',
    'J Piece (lying)',
    SizeGroup.medium,
    ['#..', '###'],
    family: 'j',
  );
  static final PieceShape jUpsideDown = _shape(
    'j_down',
    'J Piece (upside down)',
    SizeGroup.medium,
    ['##', '#.', '#.'],
    family: 'j',
  );
  static final PieceShape jFlatDown = _shape(
    'j_flat_down',
    'J Piece (lying, down)',
    SizeGroup.medium,
    ['###', '..#'],
    family: 'j',
  );

  // ── T piece (4 directions) ────────────────────────────────────────────
  static final PieceShape tPiece = _shape('t', 'T Piece', SizeGroup.medium, [
    '###',
    '.#.',
  ]);
  static final PieceShape tUp = _shape(
    't_up',
    'T Piece (up)',
    SizeGroup.medium,
    ['.#.', '###'],
    family: 't',
  );
  static final PieceShape tRight = _shape(
    't_right',
    'T Piece (right)',
    SizeGroup.medium,
    ['#.', '##', '#.'],
    family: 't',
  );
  static final PieceShape tLeft = _shape(
    't_left',
    'T Piece (left)',
    SizeGroup.medium,
    ['.#', '##', '.#'],
    family: 't',
  );

  // ── Zigzag and S ──────────────────────────────────────────────────────
  static final PieceShape zigzag = _shape(
    'zigzag',
    'Zigzag',
    SizeGroup.medium,
    ['##.', '.##'],
  );
  static final PieceShape vZigzag = _shape(
    'v_zigzag',
    'Vertical Zigzag',
    SizeGroup.medium,
    ['.#', '##', '#.'],
    family: 'zigzag',
  );

  static final PieceShape sPiece = _shape('s', 'S Piece', SizeGroup.medium, [
    '.##',
    '##.',
  ]);
  static final PieceShape vSPiece = _shape(
    'v_s',
    'Vertical S Piece',
    SizeGroup.medium,
    ['#.', '##', '.#'],
    family: 's',
  );

  static final List<PieceShape> all = List.unmodifiable([
    // Small
    single,
    domino,
    vDomino,
    line3,
    vLine3,
    corner,
    cornerTopRight,
    cornerBottomLeft,
    cornerBottomRight,
    // Medium
    line4,
    vLine4,
    square,
    lPiece,
    lFlat,
    lUpsideDown,
    lFlatUp,
    jPiece,
    jFlat,
    jUpsideDown,
    jFlatDown,
    tPiece,
    tUp,
    tRight,
    tLeft,
    zigzag,
    vZigzag,
    sPiece,
    vSPiece,
    // Large
    line5,
    vLine5,
    rectangle,
    vRectangle,
    bigCorner,
    bigCornerTopRight,
    bigCornerBottomLeft,
    bigCornerBottomRight,
    bigSquare,
  ]);

  static final Map<String, PieceShape> _byId = {
    for (final shape in all) shape.id: shape,
  };

  static final Map<String, int> _familySizes = () {
    final sizes = <String, int>{};
    for (final shape in all) {
      sizes[shape.family] = (sizes[shape.family] ?? 0) + 1;
    }
    return sizes;
  }();

  /// Looks up a shape by its stable ID (e.g. when restoring a save).
  static PieceShape? byId(String id) => _byId[id];

  /// How many directions [shape]'s family has (1 for the single box).
  static int familySize(PieceShape shape) => _familySizes[shape.family] ?? 1;

  /// All family names, in catalogue order.
  static Iterable<String> get families => _familySizes.keys;
}
