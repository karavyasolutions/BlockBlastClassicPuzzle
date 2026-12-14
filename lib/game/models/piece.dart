import 'jewel_color.dart';
import 'piece_shape.dart';

/// A concrete piece offered in the tray: a shape with one jewel colour.
class Piece {
  const Piece({required this.id, required this.shape, required this.color});

  /// Unique per generated piece, so the UI can track a specific tray piece.
  final int id;
  final PieceShape shape;
  final JewelColor color;

  @override
  String toString() => 'Piece($id, ${shape.id}, ${color.name})';
}
