import 'package:chess/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const engine = ChessRuleEngine();

  int perft(ChessBoardState board, int depth) {
    if (depth == 0) return 1;
    final moves = engine.generateLegalMoves(board);
    if (depth == 1) return moves.length;
    var nodes = 0;
    for (final m in moves) {
      nodes += perft(engine.applyMove(board, m, computeSan: false), depth - 1);
    }
    return nodes;
  }

  group('ChessRuleEngine — Perft & Core Rules', () {
    test('initial position has exact perft counts (depth 1=20, 2=400, 3=8902)', () {
      final board = ChessBoardState.initial();
      expect(perft(board, 1), 20);
      expect(perft(board, 2), 400);
      expect(perft(board, 3), 8902);
    });

    test('FEN round-trip preserves position, castling, en passant, and clocks', () {
      const fen =
          'r1bqkbnr/pppp1ppp/2n5/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R w KQkq - 2 3';
      final board = ChessBoardState.fromFen(fen);
      expect(board.toFen(), fen);
    });

    test('castling respects check, attacked transit squares, and rights revocation', () {
      // Both sides can castle freely
      final open = ChessBoardState.fromFen(
        'r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1',
      );
      final legal = engine.generateLegalMoves(open).map((m) => m.uci).toSet();
      expect(legal, contains('e1g1'));
      expect(legal, contains('e1c1'));

      // Rook on f8 attacks f1, blocking kingside castling only
      final attackedF1 = ChessBoardState.fromFen(
        '4kr2/8/8/8/8/8/8/R3K2R w KQ - 0 1',
      );
      final legal2 =
          engine.generateLegalMoves(attackedF1).map((m) => m.uci).toSet();
      expect(legal2, isNot(contains('e1g1')));
      expect(legal2, contains('e1c1'));

      // Applying kingside castle moves both King and Rook and clears White rights
      final castleMove = engine.findMoveByUci(open, 'e1g1')!;
      final after = engine.applyMove(open, castleMove);
      expect(after.pieceAt(Square.fromNotation('g1')!)?.type, PieceType.king);
      expect(after.pieceAt(Square.fromNotation('f1')!)?.type, PieceType.rook);
      expect(after.castlingRights.whiteKingside, isFalse);
      expect(after.castlingRights.whiteQueenside, isFalse);
      expect(after.lastMove?.san, 'O-O');
    });

    test('en passant capture works and rejects horizontal pin illegality', () {
      // Standard legal en passant
      var board = ChessBoardState.initial();
      for (final uci in ['e2e4', 'a7a6', 'e4e5', 'd7d5']) {
        board = engine.applyMove(board, engine.findMoveByUci(board, uci)!);
      }
      final epMove = engine.findMoveByUci(board, 'e5d6');
      expect(epMove, isNotNull);
      expect(epMove!.isEnPassant, isTrue);
      final afterEp = engine.applyMove(board, epMove);
      expect(afterEp.pieceAt(Square.fromNotation('d5')!), isNull);
      expect(afterEp.pieceAt(Square.fromNotation('d6')!)?.type, PieceType.pawn);

      // Horizontal pin edge case: White King a5, White Pawn d5, Black Pawn e5, Black Rook h5
      final pinned = ChessBoardState.fromFen('8/8/8/K2Pp2r/8/8/8/7k w - e6 0 1');
      expect(engine.findMoveByUci(pinned, 'd5e6'), isNull);
    });

    test('pawn promotion generates all 4 piece choices and updates board', () {
      final board = ChessBoardState.fromFen('7k/P7/8/8/8/8/8/4K3 w - - 0 1');
      final promos = engine
          .legalMovesFrom(board, Square.fromNotation('a7')!)
          .where((m) => m.isPromotion)
          .toList();
      expect(promos.length, 4);
      final queenPromo = engine.findMoveByUci(board, 'a7a8q')!;
      final after = engine.applyMove(board, queenPromo);
      expect(after.pieceAt(Square.fromNotation('a8')!)?.type, PieceType.queen);
      expect(after.lastMove?.san, 'a8=Q+');
    });

    test('detects checkmate (Fools Mate) and stalemate accurately', () {
      // Fool's Mate: 1. f3 e5 2. g4 Qh4#
      final fools = engine.replayUciMoves(['f2f3', 'e7e5', 'g2g4', 'd8h4']);
      final mateRes = engine.checkResult(fools);
      expect(mateRes.status, GameStatus.blackWin);
      expect(mateRes.reason, GameEndReason.checkmate);
      expect(fools.lastMove?.san, 'Qh4#');

      // Classic stalemate: Black king on h8, White king f7, White queen g6
      final stale = ChessBoardState.fromFen('7k/5K2/6Q1/8/8/8/8/8 b - - 0 1');
      final staleRes = engine.checkResult(stale);
      expect(staleRes.status, GameStatus.draw);
      expect(staleRes.reason, GameEndReason.stalemate);
    });

    test('detects insufficient material, threefold repetition, and 50-move rule', () {
      // K vs K
      expect(
        engine
            .checkResult(ChessBoardState.fromFen('4k3/8/8/8/8/8/8/4K3 w - - 0 1'))
            .reason,
        GameEndReason.insufficientMaterial,
      );
      // K+B vs K+B on same square color -> draw
      expect(
        engine
            .checkResult(
              ChessBoardState.fromFen('4k3/8/8/2b5/8/2B5/8/4K3 w - - 0 1'),
            )
            .reason,
        GameEndReason.insufficientMaterial,
      );
      // 50-move rule
      expect(
        engine
            .checkResult(
              ChessBoardState.fromFen('4k3/8/8/8/8/8/R7/4K3 w - - 100 60'),
            )
            .reason,
        GameEndReason.fiftyMoveRule,
      );
      // Threefold repetition (knights shuffle back and forth twice)
      final rep = engine.replayUciMoves([
        'g1f3', 'g8f6', 'f3g1', 'f6g8',
        'g1f3', 'g8f6', 'f3g1', 'f6g8',
      ]);
      final repRes = engine.checkResult(rep);
      expect(repRes.status, GameStatus.draw);
      expect(repRes.reason, GameEndReason.threefoldRepetition);
    });
  });
}
