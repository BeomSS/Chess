/// Player side in Chess. White always moves first.
enum ChessColor {
  white(0),
  black(1);

  const ChessColor(this.code);

  final int code;

  bool get isWhite => this == ChessColor.white;
  bool get isBlack => this == ChessColor.black;

  ChessColor get opponent =>
      this == ChessColor.white ? ChessColor.black : ChessColor.white;

  static ChessColor fromCode(int code) =>
      code == 1 ? ChessColor.black : ChessColor.white;
}
