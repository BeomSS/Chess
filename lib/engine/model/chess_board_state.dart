import '../ai/zobrist_hash.dart';
import 'castling_rights.dart';
import 'chess_color.dart';
import 'chess_move.dart';
import 'piece.dart';
import 'square.dart';

/// Immutable snapshot of a complete chess game position including full move
/// history and Zobrist position keys for threefold repetition detection.
class ChessBoardState {
  ChessBoardState({
    required List<ChessPiece?> squares,
    required this.turn,
    required this.castlingRights,
    this.enPassantTarget,
    this.halfMoveClock = 0,
    this.fullMoveNumber = 1,
    List<ChessMove> history = const [],
    List<int>? positionKeys,
    int? zobristKey,
  })  : assert(squares.length == 64),
        _squares = List<ChessPiece?>.unmodifiable(squares),
        history = List<ChessMove>.unmodifiable(history),
        zobristKey = zobristKey ??
            ZobristHash.computeBoardHash(
              squares: squares,
              turn: turn,
              castlingRights: castlingRights,
              enPassantTarget: enPassantTarget,
            ),
        positionKeys = List<int>.unmodifiable(
          positionKeys ??
              [
                zobristKey ??
                    ZobristHash.computeBoardHash(
                      squares: squares,
                      turn: turn,
                      castlingRights: castlingRights,
                      enPassantTarget: enPassantTarget,
                    ),
              ],
        );

  static const String initialFen =
      'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1';

  factory ChessBoardState.initial() => ChessBoardState.fromFen(initialFen);

  factory ChessBoardState.fromFen(
    String fen, {
    List<int>? positionKeys,
  }) {
    final parts = fen.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) {
      throw FormatException('Invalid FEN: $fen');
    }
    final squares = List<ChessPiece?>.filled(64, null);
    final ranks = parts[0].split('/');
    if (ranks.length != 8) {
      throw FormatException('FEN must have 8 ranks: $fen');
    }
    for (var row = 0; row < 8; row++) {
      var col = 0;
      for (final ch in ranks[row].split('')) {
        final emptyCount = int.tryParse(ch);
        if (emptyCount != null) {
          col += emptyCount;
        } else {
          final piece = ChessPiece.fromFenChar(ch);
          if (piece == null || col >= 8) {
            throw FormatException('Invalid FEN character "$ch" in $fen');
          }
          squares[row * 8 + col] = piece;
          col++;
        }
      }
      if (col != 8) {
        throw FormatException('Invalid rank width in FEN: ${ranks[row]}');
      }
    }

    final turn =
        (parts.length > 1 && parts[1] == 'b') ? ChessColor.black : ChessColor.white;
    final castling = parts.length > 2
        ? CastlingRights.fromFen(parts[2])
        : CastlingRights.none;
    final ep = (parts.length > 3 && parts[3] != '-')
        ? Square.fromNotation(parts[3])
        : null;
    final halfMove = parts.length > 4 ? (int.tryParse(parts[4]) ?? 0) : 0;
    final fullMove = parts.length > 5 ? (int.tryParse(parts[5]) ?? 1) : 1;

    return ChessBoardState(
      squares: squares,
      turn: turn,
      castlingRights: castling,
      enPassantTarget: ep,
      halfMoveClock: halfMove,
      fullMoveNumber: fullMove,
      positionKeys: positionKeys,
    );
  }

  final List<ChessPiece?> _squares;
  final ChessColor turn;
  final CastlingRights castlingRights;
  final Square? enPassantTarget;
  final int halfMoveClock;
  final int fullMoveNumber;
  final List<ChessMove> history;
  final int zobristKey;
  final List<int> positionKeys;

  List<ChessPiece?> get squares => _squares;

  ChessPiece? pieceAt(Square sq) => _squares[sq.index];
  ChessPiece? pieceAtIndex(int index) => _squares[index];

  int get moveCount => history.length;
  bool get isEmpty => history.isEmpty;
  bool get isNotEmpty => history.isNotEmpty;
  ChessMove? get lastMove => history.isEmpty ? null : history.last;

  Square? findKing(ChessColor color) {
    for (var i = 0; i < 64; i++) {
      final p = _squares[i];
      if (p != null && p.color == color && p.type == PieceType.king) {
        return Square.fromIndex(i);
      }
    }
    return null;
  }

  /// Counts occurrences of the current position hash for threefold repetition.
  int get currentPositionRepetitionCount {
    var count = 0;
    for (final key in positionKeys) {
      if (key == zobristKey) count++;
    }
    return count;
  }

  /// Pieces captured by [captorColor], sorted by piece value descending.
  List<PieceType> capturedPiecesBy(ChessColor captorColor) {
    final captured = <PieceType>[];
    for (final move in history) {
      if (move.movedPiece.color == captorColor && move.capturedPiece != null) {
        captured.add(move.capturedPiece!.type);
      }
    }
    captured.sort((a, b) => b.value.compareTo(a.value));
    return captured;
  }

  /// Net material score for [color] (positive means ahead in material).
  int materialAdvantage(ChessColor color) {
    var whiteSum = 0;
    var blackSum = 0;
    for (final p in _squares) {
      if (p == null || p.type == PieceType.king) continue;
      if (p.color.isWhite) {
        whiteSum += p.type.value;
      } else {
        blackSum += p.type.value;
      }
    }
    return color.isWhite ? (whiteSum - blackSum) : (blackSum - whiteSum);
  }

  String toFen() {
    final buf = StringBuffer();
    for (var row = 0; row < 8; row++) {
      var empty = 0;
      for (var col = 0; col < 8; col++) {
        final p = _squares[row * 8 + col];
        if (p == null) {
          empty++;
        } else {
          if (empty > 0) {
            buf.write(empty);
            empty = 0;
          }
          buf.write(p.fenChar);
        }
      }
      if (empty > 0) buf.write(empty);
      if (row < 7) buf.write('/');
    }
    buf
      ..write(' ')
      ..write(turn.isWhite ? 'w' : 'b')
      ..write(' ')
      ..write(castlingRights.toFen())
      ..write(' ')
      ..write(enPassantTarget?.notation ?? '-')
      ..write(' ')
      ..write(halfMoveClock)
      ..write(' ')
      ..write(fullMoveNumber);
    return buf.toString();
  }
}
