import 'piece.dart';
import 'square.dart';

/// Immutable representation of a legal chess move.
class ChessMove {
  const ChessMove({
    required this.from,
    required this.to,
    required this.movedPiece,
    this.capturedPiece,
    this.promotion,
    this.isCastleKingside = false,
    this.isCastleQueenside = false,
    this.isEnPassant = false,
    this.san = '',
  });

  final Square from;
  final Square to;
  final ChessPiece movedPiece;
  final ChessPiece? capturedPiece;
  final PieceType? promotion;
  final bool isCastleKingside;
  final bool isCastleQueenside;
  final bool isEnPassant;

  /// Standard Algebraic Notation populated when applied to a board (e.g. `Nf3`, `O-O`, `Qxf7#`).
  final String san;

  bool get isCapture => capturedPiece != null || isEnPassant;
  bool get isCastle => isCastleKingside || isCastleQueenside;
  bool get isPromotion => promotion != null;

  /// Compact unambiguous UCI coordinate string (e.g. `e2e4`, `e7e8q`).
  String get uci =>
      '${from.notation}${to.notation}${promotion?.fenLetter ?? ''}';

  String get displayNotation => san.isNotEmpty ? san : uci;

  ChessMove withSan(String sanNotation) => ChessMove(
        from: from,
        to: to,
        movedPiece: movedPiece,
        capturedPiece: capturedPiece,
        promotion: promotion,
        isCastleKingside: isCastleKingside,
        isCastleQueenside: isCastleQueenside,
        isEnPassant: isEnPassant,
        san: sanNotation,
      );

  @override
  bool operator ==(Object other) =>
      other is ChessMove &&
      other.from == from &&
      other.to == to &&
      other.promotion == promotion;

  @override
  int get hashCode => Object.hash(from, to, promotion);

  @override
  String toString() => displayNotation;
}
