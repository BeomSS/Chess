/// Immutable 8x8 chessboard square coordinate.
///
/// Row `0` is Rank 8 (Black's back rank, top of standard board).
/// Row `7` is Rank 1 (White's back rank, bottom of standard board).
/// Col `0` is File `a`, Col `7` is File `h`.
class Square {
  const Square(this.row, this.col);

  factory Square.fromIndex(int index) => Square(index ~/ 8, index % 8);

  static Square? fromNotation(String notation) {
    if (notation.length != 2) return null;
    final col = notation.codeUnitAt(0) - 97; // 'a'
    final rank = notation.codeUnitAt(1) - 48; // '1'..'8'
    if (col < 0 || col > 7 || rank < 1 || rank > 8) return null;
    return Square(8 - rank, col);
  }

  final int row;
  final int col;

  bool get isValid => row >= 0 && row < 8 && col >= 0 && col < 8;

  int get index => row * 8 + col;

  /// Rank number `1..8` (White's back rank is 1, Black's is 8).
  int get rank => 8 - row;

  /// File letter `'a'..'h'`.
  String get file => String.fromCharCode(97 + col);

  /// Standard algebraic square notation, e.g. `'e4'`.
  String get notation => '$file$rank';

  /// True for light squares (a8 is light: row=0, col=0 => (0+0)%2 == 0).
  bool get isLight => (row + col).isEven;

  @override
  bool operator ==(Object other) =>
      other is Square && other.row == row && other.col == col;

  @override
  int get hashCode => index;

  @override
  String toString() => notation;
}
