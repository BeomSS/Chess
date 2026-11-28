import 'chess_color.dart';

/// Standard six chess piece types.
enum PieceType {
  pawn(code: 1, value: 1, centipawns: 100, sanLetter: '', fenLetter: 'p'),
  knight(code: 2, value: 3, centipawns: 320, sanLetter: 'N', fenLetter: 'n'),
  bishop(code: 3, value: 3, centipawns: 330, sanLetter: 'B', fenLetter: 'b'),
  rook(code: 4, value: 5, centipawns: 500, sanLetter: 'R', fenLetter: 'r'),
  queen(code: 5, value: 9, centipawns: 900, sanLetter: 'Q', fenLetter: 'q'),
  king(code: 6, value: 0, centipawns: 20000, sanLetter: 'K', fenLetter: 'k');

  const PieceType({
    required this.code,
    required this.value,
    required this.centipawns,
    required this.sanLetter,
    required this.fenLetter,
  });

  final int code;
  final int value;
  final int centipawns;
  final String sanLetter;
  final String fenLetter;

  static const List<PieceType> promotionChoices = [
    PieceType.queen,
    PieceType.rook,
    PieceType.bishop,
    PieceType.knight,
  ];

  static PieceType? fromFenChar(String ch) => switch (ch.toLowerCase()) {
        'p' => PieceType.pawn,
        'n' => PieceType.knight,
        'b' => PieceType.bishop,
        'r' => PieceType.rook,
        'q' => PieceType.queen,
        'k' => PieceType.king,
        _ => null,
      };
}

/// An immutable chess piece combining [color] and [type].
class ChessPiece {
  const ChessPiece(this.color, this.type);

  final ChessColor color;
  final PieceType type;

  /// Compact signed piece code for fast search arrays:
  /// `+1..+6` for White (P,N,B,R,Q,K), `-1..-6` for Black, `0` for empty.
  int get signedCode => color.isWhite ? type.code : -type.code;

  /// 0..11 index for Zobrist hashing tables.
  int get zobristIndex => (color.isWhite ? 0 : 6) + (type.code - 1);

  String get fenChar =>
      color.isWhite ? type.fenLetter.toUpperCase() : type.fenLetter;

  static ChessPiece? fromSignedCode(int code) {
    if (code == 0) return null;
    final color = code > 0 ? ChessColor.white : ChessColor.black;
    final absCode = code.abs();
    final type = PieceType.values[absCode - 1];
    return ChessPiece(color, type);
  }

  static ChessPiece? fromFenChar(String ch) {
    final type = PieceType.fromFenChar(ch);
    if (type == null) return null;
    final isUpper = ch == ch.toUpperCase();
    return ChessPiece(isUpper ? ChessColor.white : ChessColor.black, type);
  }

  @override
  bool operator ==(Object other) =>
      other is ChessPiece && other.color == color && other.type == type;

  @override
  int get hashCode => Object.hash(color, type);

  @override
  String toString() => fenChar;
}
