import '../ai/zobrist_hash.dart';
import '../model/castling_rights.dart';
import '../model/chess_board_state.dart';
import '../model/chess_color.dart';
import '../model/chess_move.dart';
import '../model/game_result.dart';
import '../model/piece.dart';
import '../model/square.dart';

/// Complete FIDE standard Chess rule engine:
/// - Legal move generation (including castling, en passant, promotions, pins)
/// - Check, checkmate, stalemate, insufficient material, threefold repetition,
///   and 50-move draw detection
/// - Standard Algebraic Notation (SAN) formatting & UCI move replay/undo.
class ChessRuleEngine {
  const ChessRuleEngine();

  static const List<(int, int)> _knightOffsets = [
    (-2, -1),
    (-2, 1),
    (-1, -2),
    (-1, 2),
    (1, -2),
    (1, 2),
    (2, -1),
    (2, 1),
  ];

  static const List<(int, int)> _kingOffsets = [
    (-1, -1),
    (-1, 0),
    (-1, 1),
    (0, -1),
    (0, 1),
    (1, -1),
    (1, 0),
    (1, 1),
  ];

  static const List<(int, int)> _bishopDirs = [
    (-1, -1),
    (-1, 1),
    (1, -1),
    (1, 1),
  ];

  static const List<(int, int)> _rookDirs = [
    (-1, 0),
    (1, 0),
    (0, -1),
    (0, 1),
  ];

  static const List<(int, int)> _queenDirs = [
    (-1, -1),
    (-1, 0),
    (-1, 1),
    (0, -1),
    (0, 1),
    (1, -1),
    (1, 0),
    (1, 1),
  ];

  /// Returns true if [target] is attacked by any piece belonging to [byColor].
  bool isSquareAttacked(
    List<ChessPiece?> squares,
    Square target,
    ChessColor byColor,
  ) {
    final r = target.row;
    final c = target.col;

    // 1. Pawn attacks: a White pawn attacks diagonally UP (from row+1),
    // a Black pawn attacks diagonally DOWN (from row-1).
    final pawnSrcRow = byColor.isWhite ? r + 1 : r - 1;
    if (pawnSrcRow >= 0 && pawnSrcRow < 8) {
      for (final dc in const [-1, 1]) {
        final pc = c + dc;
        if (pc >= 0 && pc < 8) {
          final p = squares[pawnSrcRow * 8 + pc];
          if (p != null && p.color == byColor && p.type == PieceType.pawn) {
            return true;
          }
        }
      }
    }

    // 2. Knight attacks
    for (final (dr, dc) in _knightOffsets) {
      final nr = r + dr;
      final nc = c + dc;
      if (nr >= 0 && nr < 8 && nc >= 0 && nc < 8) {
        final p = squares[nr * 8 + nc];
        if (p != null && p.color == byColor && p.type == PieceType.knight) {
          return true;
        }
      }
    }

    // 3. King attacks
    for (final (dr, dc) in _kingOffsets) {
      final nr = r + dr;
      final nc = c + dc;
      if (nr >= 0 && nr < 8 && nc >= 0 && nc < 8) {
        final p = squares[nr * 8 + nc];
        if (p != null && p.color == byColor && p.type == PieceType.king) {
          return true;
        }
      }
    }

    // 4. Diagonal sliders (Bishop / Queen)
    for (final (dr, dc) in _bishopDirs) {
      var nr = r + dr;
      var nc = c + dc;
      while (nr >= 0 && nr < 8 && nc >= 0 && nc < 8) {
        final p = squares[nr * 8 + nc];
        if (p != null) {
          if (p.color == byColor &&
              (p.type == PieceType.bishop || p.type == PieceType.queen)) {
            return true;
          }
          break;
        }
        nr += dr;
        nc += dc;
      }
    }

    // 5. Orthogonal sliders (Rook / Queen)
    for (final (dr, dc) in _rookDirs) {
      var nr = r + dr;
      var nc = c + dc;
      while (nr >= 0 && nr < 8 && nc >= 0 && nc < 8) {
        final p = squares[nr * 8 + nc];
        if (p != null) {
          if (p.color == byColor &&
              (p.type == PieceType.rook || p.type == PieceType.queen)) {
            return true;
          }
          break;
        }
        nr += dr;
        nc += dc;
      }
    }

    return false;
  }

  /// Returns true if [color]'s king is currently in check.
  bool isInCheck(ChessBoardState board, ChessColor color) {
    final kingSq = board.findKing(color);
    if (kingSq == null) return false;
    return isSquareAttacked(board.squares, kingSq, color.opponent);
  }

  /// Generates all strictly legal moves for the side to move in [board].
  List<ChessMove> generateLegalMoves(ChessBoardState board) {
    final pseudo = _generatePseudoLegalMoves(board);
    final legal = <ChessMove>[];
    for (final move in pseudo) {
      if (_isMoveLegal(board, move)) {
        legal.add(move);
      }
    }
    return legal;
  }

  /// Generates all strictly legal moves starting from [from].
  List<ChessMove> legalMovesFrom(ChessBoardState board, Square from) {
    final piece = board.pieceAt(from);
    if (piece == null || piece.color != board.turn) return const [];
    final pseudo = <ChessMove>[];
    _generatePseudoMovesForSquare(board, from, piece, pseudo);
    return [
      for (final m in pseudo)
        if (_isMoveLegal(board, m)) m,
    ];
  }

  /// Finds the legal [ChessMove] matching a UCI string (e.g. `'e2e4'`, `'e7e8q'`).
  ChessMove? findMoveByUci(ChessBoardState board, String uci) {
    final normalized = uci.trim().toLowerCase();
    for (final move in generateLegalMoves(board)) {
      if (move.uci == normalized) return move;
    }
    return null;
  }

  /// Applies a legal [move] to [board], returning the next immutable
  /// [ChessBoardState] with SAN notation, Zobrist hash, castling rights,
  /// en passant target, and repetition history updated.
  ChessBoardState applyMove(
    ChessBoardState board,
    ChessMove move, {
    bool computeSan = true,
  }) {
    final nextSquares = List<ChessPiece?>.from(board.squares);
    final color = move.movedPiece.color;

    nextSquares[move.from.index] = null;

    if (move.isEnPassant) {
      final capturedRow = move.from.row;
      nextSquares[capturedRow * 8 + move.to.col] = null;
    }

    if (move.isCastleKingside) {
      final row = color.isWhite ? 7 : 0;
      nextSquares[row * 8 + 5] = nextSquares[row * 8 + 7];
      nextSquares[row * 8 + 7] = null;
    } else if (move.isCastleQueenside) {
      final row = color.isWhite ? 7 : 0;
      nextSquares[row * 8 + 3] = nextSquares[row * 8 + 0];
      nextSquares[row * 8 + 0] = null;
    }

    final placedPiece = move.promotion != null
        ? ChessPiece(color, move.promotion!)
        : move.movedPiece;
    nextSquares[move.to.index] = placedPiece;

    // Update castling rights
    var wk = board.castlingRights.whiteKingside;
    var wq = board.castlingRights.whiteQueenside;
    var bk = board.castlingRights.blackKingside;
    var bq = board.castlingRights.blackQueenside;

    if (move.movedPiece.type == PieceType.king) {
      if (color.isWhite) {
        wk = false;
        wq = false;
      } else {
        bk = false;
        bq = false;
      }
    }
    if (move.from.index == 63 || move.to.index == 63) wk = false; // h1
    if (move.from.index == 56 || move.to.index == 56) wq = false; // a1
    if (move.from.index == 7 || move.to.index == 7) bk = false; // h8
    if (move.from.index == 0 || move.to.index == 0) bq = false; // a8

    final nextCastling = CastlingRights(
      whiteKingside: wk,
      whiteQueenside: wq,
      blackKingside: bk,
      blackQueenside: bq,
    );

    // Update en passant square (only if a pawn moved 2 squares)
    Square? nextEp;
    if (move.movedPiece.type == PieceType.pawn &&
        (move.from.row - move.to.row).abs() == 2) {
      nextEp = Square((move.from.row + move.to.row) ~/ 2, move.from.col);
    }

    final nextHalfMove =
        (move.movedPiece.type == PieceType.pawn || move.isCapture)
            ? 0
            : board.halfMoveClock + 1;
    final nextFullMove =
        color.isBlack ? board.fullMoveNumber + 1 : board.fullMoveNumber;
    final nextTurn = color.opponent;

    final nextHash = ZobristHash.computeBoardHash(
      squares: nextSquares,
      turn: nextTurn,
      castlingRights: nextCastling,
      enPassantTarget: nextEp,
    );

    final nextPositionKeys = [...board.positionKeys, nextHash];

    // Build preliminary state to detect check/checkmate suffix for SAN.
    final preState = ChessBoardState(
      squares: nextSquares,
      turn: nextTurn,
      castlingRights: nextCastling,
      enPassantTarget: nextEp,
      halfMoveClock: nextHalfMove,
      fullMoveNumber: nextFullMove,
      history: board.history,
      positionKeys: nextPositionKeys,
      zobristKey: nextHash,
    );

    final recordedMove =
        computeSan ? move.withSan(_formatSan(board, preState, move)) : move;

    return ChessBoardState(
      squares: nextSquares,
      turn: nextTurn,
      castlingRights: nextCastling,
      enPassantTarget: nextEp,
      halfMoveClock: nextHalfMove,
      fullMoveNumber: nextFullMove,
      history: [...board.history, recordedMove],
      positionKeys: nextPositionKeys,
      zobristKey: nextHash,
    );
  }

  /// Replays a sequence of UCI moves from the standard initial position.
  ChessBoardState replayUciMoves(List<String> uciMoves) {
    var current = ChessBoardState.initial();
    for (final uci in uciMoves) {
      final move = findMoveByUci(current, uci);
      if (move == null) break;
      current = applyMove(current, move);
    }
    return current;
  }

  /// Reconstructs the board state after undoing [steps] half-moves.
  ChessBoardState undo(ChessBoardState board, {int steps = 1}) {
    if (steps <= 0 || board.history.isEmpty) return board;
    final keepCount = (board.history.length - steps).clamp(0, board.history.length);
    final keptUcis = [
      for (var i = 0; i < keepCount; i++) board.history[i].uci,
    ];
    return replayUciMoves(keptUcis);
  }

  /// Evaluates whether the game in [board] has ended by checkmate, stalemate,
  /// insufficient material, threefold repetition, or 50-move rule.
  GameResult checkResult(ChessBoardState board) {
    final legalMoves = generateLegalMoves(board);
    if (legalMoves.isEmpty) {
      if (isInCheck(board, board.turn)) {
        return GameResult.checkmate(winner: board.turn.opponent);
      }
      return GameResult.draw(GameEndReason.stalemate);
    }

    if (isInsufficientMaterial(board)) {
      return GameResult.draw(GameEndReason.insufficientMaterial);
    }

    if (board.currentPositionRepetitionCount >= 3) {
      return GameResult.draw(GameEndReason.threefoldRepetition);
    }

    if (board.halfMoveClock >= 100) {
      return GameResult.draw(GameEndReason.fiftyMoveRule);
    }

    return GameResult.ongoing;
  }

  /// Returns true when neither side can possibly force a checkmate.
  bool isInsufficientMaterial(ChessBoardState board) {
    final whiteMinors = <(PieceType, bool)>[]; // (type, isLightSquare)
    final blackMinors = <(PieceType, bool)>[];

    for (var i = 0; i < 64; i++) {
      final p = board.squares[i];
      if (p == null || p.type == PieceType.king) continue;
      if (p.type == PieceType.pawn ||
          p.type == PieceType.rook ||
          p.type == PieceType.queen) {
        return false;
      }
      final sq = Square.fromIndex(i);
      if (p.color.isWhite) {
        whiteMinors.add((p.type, sq.isLight));
      } else {
        blackMinors.add((p.type, sq.isLight));
      }
    }

    final totalMinors = whiteMinors.length + blackMinors.length;
    if (totalMinors <= 1) {
      // K vs K, K+B vs K, K+N vs K
      return true;
    }

    // K+B vs K+B with bishops on the same square color
    if (whiteMinors.length == 1 &&
        blackMinors.length == 1 &&
        whiteMinors.first.$1 == PieceType.bishop &&
        blackMinors.first.$1 == PieceType.bishop &&
        whiteMinors.first.$2 == blackMinors.first.$2) {
      return true;
    }

    return false;
  }

  List<ChessMove> _generatePseudoLegalMoves(ChessBoardState board) {
    final moves = <ChessMove>[];
    for (var i = 0; i < 64; i++) {
      final piece = board.squares[i];
      if (piece == null || piece.color != board.turn) continue;
      _generatePseudoMovesForSquare(board, Square.fromIndex(i), piece, moves);
    }
    return moves;
  }

  void _generatePseudoMovesForSquare(
    ChessBoardState board,
    Square from,
    ChessPiece piece,
    List<ChessMove> out,
  ) {
    switch (piece.type) {
      case PieceType.pawn:
        _genPawnMoves(board, from, piece, out);
      case PieceType.knight:
        _genSteppedMoves(board, from, piece, _knightOffsets, out);
      case PieceType.bishop:
        _genSliderMoves(board, from, piece, _bishopDirs, out);
      case PieceType.rook:
        _genSliderMoves(board, from, piece, _rookDirs, out);
      case PieceType.queen:
        _genSliderMoves(board, from, piece, _queenDirs, out);
      case PieceType.king:
        _genSteppedMoves(board, from, piece, _kingOffsets, out);
        _genCastlingMoves(board, from, piece, out);
    }
  }

  void _genPawnMoves(
    ChessBoardState board,
    Square from,
    ChessPiece piece,
    List<ChessMove> out,
  ) {
    final dir = piece.color.isWhite ? -1 : 1;
    final startRow = piece.color.isWhite ? 6 : 1;
    final promoRow = piece.color.isWhite ? 0 : 7;

    // Single push
    final oneRow = from.row + dir;
    if (oneRow >= 0 && oneRow < 8) {
      final oneSq = Square(oneRow, from.col);
      if (board.pieceAt(oneSq) == null) {
        if (oneRow == promoRow) {
          for (final promo in PieceType.promotionChoices) {
            out.add(ChessMove(
              from: from,
              to: oneSq,
              movedPiece: piece,
              promotion: promo,
            ));
          }
        } else {
          out.add(ChessMove(from: from, to: oneSq, movedPiece: piece));
          // Double push from starting rank
          if (from.row == startRow) {
            final twoSq = Square(from.row + dir * 2, from.col);
            if (board.pieceAt(twoSq) == null) {
              out.add(ChessMove(from: from, to: twoSq, movedPiece: piece));
            }
          }
        }
      }
    }

    // Diagonal captures & en passant
    for (final dc in const [-1, 1]) {
      final nc = from.col + dc;
      if (oneRow < 0 || oneRow >= 8 || nc < 0 || nc >= 8) continue;
      final targetSq = Square(oneRow, nc);
      final targetPiece = board.pieceAt(targetSq);

      if (targetPiece != null && targetPiece.color != piece.color) {
        if (oneRow == promoRow) {
          for (final promo in PieceType.promotionChoices) {
            out.add(ChessMove(
              from: from,
              to: targetSq,
              movedPiece: piece,
              capturedPiece: targetPiece,
              promotion: promo,
            ));
          }
        } else {
          out.add(ChessMove(
            from: from,
            to: targetSq,
            movedPiece: piece,
            capturedPiece: targetPiece,
          ));
        }
      } else if (board.enPassantTarget == targetSq) {
        final epPawn = board.pieceAt(Square(from.row, nc));
        if (epPawn != null &&
            epPawn.color != piece.color &&
            epPawn.type == PieceType.pawn) {
          out.add(ChessMove(
            from: from,
            to: targetSq,
            movedPiece: piece,
            capturedPiece: epPawn,
            isEnPassant: true,
          ));
        }
      }
    }
  }

  void _genSteppedMoves(
    ChessBoardState board,
    Square from,
    ChessPiece piece,
    List<(int, int)> offsets,
    List<ChessMove> out,
  ) {
    for (final (dr, dc) in offsets) {
      final nr = from.row + dr;
      final nc = from.col + dc;
      if (nr < 0 || nr >= 8 || nc < 0 || nc >= 8) continue;
      final to = Square(nr, nc);
      final target = board.pieceAt(to);
      if (target == null || target.color != piece.color) {
        out.add(ChessMove(
          from: from,
          to: to,
          movedPiece: piece,
          capturedPiece: target,
        ));
      }
    }
  }

  void _genSliderMoves(
    ChessBoardState board,
    Square from,
    ChessPiece piece,
    List<(int, int)> dirs,
    List<ChessMove> out,
  ) {
    for (final (dr, dc) in dirs) {
      var nr = from.row + dr;
      var nc = from.col + dc;
      while (nr >= 0 && nr < 8 && nc >= 0 && nc < 8) {
        final to = Square(nr, nc);
        final target = board.pieceAt(to);
        if (target == null) {
          out.add(ChessMove(from: from, to: to, movedPiece: piece));
        } else {
          if (target.color != piece.color) {
            out.add(ChessMove(
              from: from,
              to: to,
              movedPiece: piece,
              capturedPiece: target,
            ));
          }
          break;
        }
        nr += dr;
        nc += dc;
      }
    }
  }

  void _genCastlingMoves(
    ChessBoardState board,
    Square from,
    ChessPiece piece,
    List<ChessMove> out,
  ) {
    final color = piece.color;
    final row = color.isWhite ? 7 : 0;
    if (from.row != row || from.col != 4) return;
    final enemy = color.opponent;
    if (isSquareAttacked(board.squares, from, enemy)) return;

    final canKingside = color.isWhite
        ? board.castlingRights.whiteKingside
        : board.castlingRights.blackKingside;
    if (canKingside) {
      final fSq = Square(row, 5);
      final gSq = Square(row, 6);
      final hRook = board.pieceAt(Square(row, 7));
      if (hRook != null &&
          hRook.color == color &&
          hRook.type == PieceType.rook &&
          board.pieceAt(fSq) == null &&
          board.pieceAt(gSq) == null &&
          !isSquareAttacked(board.squares, fSq, enemy) &&
          !isSquareAttacked(board.squares, gSq, enemy)) {
        out.add(ChessMove(
          from: from,
          to: gSq,
          movedPiece: piece,
          isCastleKingside: true,
        ));
      }
    }

    final canQueenside = color.isWhite
        ? board.castlingRights.whiteQueenside
        : board.castlingRights.blackQueenside;
    if (canQueenside) {
      final dSq = Square(row, 3);
      final cSq = Square(row, 2);
      final bSq = Square(row, 1);
      final aRook = board.pieceAt(Square(row, 0));
      if (aRook != null &&
          aRook.color == color &&
          aRook.type == PieceType.rook &&
          board.pieceAt(dSq) == null &&
          board.pieceAt(cSq) == null &&
          board.pieceAt(bSq) == null &&
          !isSquareAttacked(board.squares, dSq, enemy) &&
          !isSquareAttacked(board.squares, cSq, enemy)) {
        out.add(ChessMove(
          from: from,
          to: cSq,
          movedPiece: piece,
          isCastleQueenside: true,
        ));
      }
    }
  }

  bool _isMoveLegal(ChessBoardState board, ChessMove move) {
    final testSquares = List<ChessPiece?>.from(board.squares);
    final color = move.movedPiece.color;

    testSquares[move.from.index] = null;
    if (move.isEnPassant) {
      testSquares[move.from.row * 8 + move.to.col] = null;
    }
    if (move.isCastleKingside) {
      final row = color.isWhite ? 7 : 0;
      testSquares[row * 8 + 5] = testSquares[row * 8 + 7];
      testSquares[row * 8 + 7] = null;
    } else if (move.isCastleQueenside) {
      final row = color.isWhite ? 7 : 0;
      testSquares[row * 8 + 3] = testSquares[row * 8 + 0];
      testSquares[row * 8 + 0] = null;
    }
    testSquares[move.to.index] = move.promotion != null
        ? ChessPiece(color, move.promotion!)
        : move.movedPiece;

    Square? kingSq;
    if (move.movedPiece.type == PieceType.king) {
      kingSq = move.to;
    } else {
      for (var i = 0; i < 64; i++) {
        final p = testSquares[i];
        if (p != null && p.color == color && p.type == PieceType.king) {
          kingSq = Square.fromIndex(i);
          break;
        }
      }
    }
    if (kingSq == null) return false;
    return !isSquareAttacked(testSquares, kingSq, color.opponent);
  }

  String _formatSan(
    ChessBoardState before,
    ChessBoardState after,
    ChessMove move,
  ) {
    final buf = StringBuffer();
    if (move.isCastleKingside) {
      buf.write('O-O');
    } else if (move.isCastleQueenside) {
      buf.write('O-O-O');
    } else {
      if (move.movedPiece.type == PieceType.pawn) {
        if (move.isCapture) {
          buf.write(move.from.file);
          buf.write('x');
        }
        buf.write(move.to.notation);
        if (move.promotion != null) {
          buf.write('=${move.promotion!.sanLetter}');
        }
      } else {
        buf.write(move.movedPiece.type.sanLetter);
        // Disambiguation if another identical piece can reach the same square
        final peers = generateLegalMoves(before).where(
          (m) =>
              m.from != move.from &&
              m.to == move.to &&
              m.movedPiece.type == move.movedPiece.type,
        );
        if (peers.isNotEmpty) {
          final sameFile = peers.any((m) => m.from.col == move.from.col);
          final sameRank = peers.any((m) => m.from.row == move.from.row);
          if (!sameFile) {
            buf.write(move.from.file);
          } else if (!sameRank) {
            buf.write(move.from.rank);
          } else {
            buf.write(move.from.notation);
          }
        }
        if (move.isCapture) buf.write('x');
        buf.write(move.to.notation);
      }
    }

    if (isInCheck(after, after.turn)) {
      final hasReply = generateLegalMoves(after).isNotEmpty;
      buf.write(hasReply ? '+' : '#');
    }

    return buf.toString();
  }
}
