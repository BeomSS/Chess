import 'dart:typed_data';

import '../model/castling_rights.dart';
import '../model/chess_color.dart';
import '../model/piece.dart';
import '../model/square.dart';

/// Deterministic Zobrist hashing keys for Chess positions (12 pieces x 64 squares,
/// side to move, 16 castling masks, and 8 en-passant files).
class ZobristHash {
  const ZobristHash._();

  static final Int64List pieceKeys = _initPieceKeys();
  static final Int64List castlingKeys = _initCastlingKeys();
  static final Int64List enPassantFileKeys = _initEnPassantKeys();
  static final int sideToMoveKey = _nextRand(0x9E3779B97F4A7C15);

  static int _seed = 0x243F6A8885A308D3;

  static int _nextRand([int? overrideSeed]) {
    var x = overrideSeed ?? _seed;
    x ^= (x << 13);
    x ^= (x >>> 7);
    x ^= (x << 17);
    if (overrideSeed == null) {
      _seed = x;
    }
    return x;
  }

  static Int64List _initPieceKeys() {
    final table = Int64List(12 * 64);
    for (var i = 0; i < table.length; i++) {
      table[i] = _nextRand();
    }
    return table;
  }

  static Int64List _initCastlingKeys() {
    final table = Int64List(16);
    for (var i = 0; i < 16; i++) {
      table[i] = _nextRand();
    }
    return table;
  }

  static Int64List _initEnPassantKeys() {
    final table = Int64List(8);
    for (var i = 0; i < 8; i++) {
      table[i] = _nextRand();
    }
    return table;
  }

  static int pieceKeyForIndex(int zobristPieceIndex, int squareIndex) =>
      pieceKeys[zobristPieceIndex * 64 + squareIndex];

  static int pieceKeyForSignedCode(int signedCode, int squareIndex) {
    final pieceIdx = signedCode > 0 ? (signedCode - 1) : (6 + (-signedCode - 1));
    return pieceKeys[pieceIdx * 64 + squareIndex];
  }

  static int computeBoardHash({
    required List<ChessPiece?> squares,
    required ChessColor turn,
    required CastlingRights castlingRights,
    required Square? enPassantTarget,
  }) {
    var hash = 0;
    for (var i = 0; i < 64; i++) {
      final p = squares[i];
      if (p != null) {
        hash ^= pieceKeyForIndex(p.zobristIndex, i);
      }
    }
    if (turn.isBlack) {
      hash ^= sideToMoveKey;
    }
    hash ^= castlingKeys[castlingRights.mask];
    if (enPassantTarget != null) {
      hash ^= enPassantFileKeys[enPassantTarget.col];
    }
    return hash;
  }
}
