/// Immutable castling availability bitmask.
class CastlingRights {
  const CastlingRights({
    this.whiteKingside = true,
    this.whiteQueenside = true,
    this.blackKingside = true,
    this.blackQueenside = true,
  });

  static const CastlingRights all = CastlingRights();
  static const CastlingRights none = CastlingRights(
    whiteKingside: false,
    whiteQueenside: false,
    blackKingside: false,
    blackQueenside: false,
  );

  factory CastlingRights.fromMask(int mask) => CastlingRights(
        whiteKingside: (mask & 1) != 0,
        whiteQueenside: (mask & 2) != 0,
        blackKingside: (mask & 4) != 0,
        blackQueenside: (mask & 8) != 0,
      );

  factory CastlingRights.fromFen(String fen) {
    if (fen == '-' || fen.isEmpty) return CastlingRights.none;
    return CastlingRights(
      whiteKingside: fen.contains('K'),
      whiteQueenside: fen.contains('Q'),
      blackKingside: fen.contains('k'),
      blackQueenside: fen.contains('q'),
    );
  }

  final bool whiteKingside;
  final bool whiteQueenside;
  final bool blackKingside;
  final bool blackQueenside;

  int get mask =>
      (whiteKingside ? 1 : 0) |
      (whiteQueenside ? 2 : 0) |
      (blackKingside ? 4 : 0) |
      (blackQueenside ? 8 : 0);

  String toFen() {
    final buf = StringBuffer();
    if (whiteKingside) buf.write('K');
    if (whiteQueenside) buf.write('Q');
    if (blackKingside) buf.write('k');
    if (blackQueenside) buf.write('q');
    return buf.isEmpty ? '-' : buf.toString();
  }

  CastlingRights copyWith({
    bool? whiteKingside,
    bool? whiteQueenside,
    bool? blackKingside,
    bool? blackQueenside,
  }) =>
      CastlingRights(
        whiteKingside: whiteKingside ?? this.whiteKingside,
        whiteQueenside: whiteQueenside ?? this.whiteQueenside,
        blackKingside: blackKingside ?? this.blackKingside,
        blackQueenside: blackQueenside ?? this.blackQueenside,
      );

  @override
  bool operator ==(Object other) =>
      other is CastlingRights && other.mask == mask;

  @override
  int get hashCode => mask;
}
